/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : statistics.sas
 Purpose   : Compute incidence, categorical and continuous summaries
**************************************************************************/
%macro Incidence(suffix=counts,den=_tlf_den);
    %local bad;
    data _tlf_expand;
        set _tlf_members;
        output;
        if COLID ne &_NCOL. then do; COLID=&_NCOL.; output; end;
    run;
    proc sort data=_tlf_expand out=_tlf_unique nodupkey;
        by SOCN ROWNUM COLID STUDYID USUBJID;
    run;
    proc sql;
        create table _tlf_n as
        select SOCN,ROWNUM,COLID,count(*) as N
        from _tlf_unique group by SOCN,ROWNUM,COLID;
        create table _tlf_grid as
        select s.*,t.COLID,t._TRTLBL,t.DENOM,coalesce(n.N,0) as N
        from _tlf_shell as s cross join &den as t
        left join _tlf_n as n
          on s.SOCN=n.SOCN and s.ROWNUM=n.ROWNUM and t.COLID=n.COLID
        order by SOCN,ROWNUM,COLID;
    quit;
    %if &syserr>4 %then %do;
        %let _ok=0; %let _reason=SAS error building incidence grid; %return;
    %end;
    proc sql noprint;
        select count(*) into :bad trimmed from _tlf_grid
        where N<0 or N>DENOM or DENOM<=0;
    quit;
    %if &bad>0 %then %do;
        %let _ok=0; %let _reason=Incidence n outside zero to column denominator;
        %return;
    %end;
    data _tlf_piece;
        set _tlf_grid;
        length STATTYPE $12 VALUE $60;
        if SHOWSTAT then do;
            PCT=100*N/DENOM;
            VALUE=strip(put(N,best12.))||' ('||strip(put(PCT,6.1))||'%)';
            STATTYPE='NPCT';
        end;
        else do; STATTYPE='TEXT'; VALUE=' '; PCT=.; end;
    run;
    data qc.&_id.&suffix; set _tlf_piece; run;
    proc append base=_tlf_cells
        data=_tlf_piece(keep=SOCN ROWNUM RTYPE COLID TXTVar STATTYPE VALUE);
    run;
%mend;

%macro Cat_Component(var=,group=,label=,suffix=,pop=_tlf_pop,den=_tlf_den);
    data _tlf_catsrc;
        length CATEGORY $1000;
        set &pop(keep=STUDYID USUBJID _TRTID &var);
        CATEGORY=coalescec(strip(&var),'[Missing]');
    run;
    proc sort data=_tlf_catsrc(keep=CATEGORY) out=_tlf_cats nodupkey;
        by CATEGORY;
    run;
    data _tlf_catmap;
        set _tlf_cats; ROWNUM=_n_;
    run;
    data _tlf_shell;
        length TXTVar $1000;
        SOCN=&group.; ROWNUM=0; RTYPE=1; SHOWSTAT=0;
        TXTVar="&label."; output;
        do until(done);
            set _tlf_catmap end=done;
            TXTVar="&_LineIndent1."||strip(CATEGORY);
            RTYPE=2; SHOWSTAT=1; output;
        end;
        stop;
        keep SOCN ROWNUM RTYPE SHOWSTAT TXTVar;
    run;
    proc sql;
        create table _tlf_members as
        select a.STUDYID,a.USUBJID,a._TRTID as COLID,
               &group. as SOCN,b.ROWNUM
        from _tlf_catsrc as a inner join _tlf_catmap as b
          on a.CATEGORY=b.CATEGORY;
    quit;
    %Incidence(suffix=&suffix,den=&den);
%mend;

%macro Continuous(suffix=stats,den=_tlf_den);
    %local dup bad;
    proc sql;
        create table _tlf_numdups as
        select STUDYID,USUBJID,SOCN,count(*) as NR
        from _tlf_values group by STUDYID,USUBJID,SOCN
        having calculated NR>1;
    quit;
    %nobs(_tlf_numdups,dup);
    %if not &_ok %then %return;
    %if &dup>0 %then %do;
        data qc.&_id.dups; set _tlf_numdups; run;
        %let _ok=0;
        %let _reason=Multiple records per subject and analysis stratum - see QC duplicates;
        %return;
    %end;
    data qc.&_id.&suffix.ad; set _tlf_values; run;
    data _tlf_numall;
        set _tlf_values;
        output;
        if COLID ne &_NCOL. then do; COLID=&_NCOL.; output; end;
    run;
    proc means data=_tlf_numall nway noprint vardef=df qntldef=5 qmethod=os;
        class SOCN COLID;
        var ANALVAL;
        output out=_tlf_numstat(drop=_type_ _freq_)
            n=N mean=MEAN std=SD median=MEDIAN q1=Q1 q3=Q3 min=MIN max=MAX;
    run;
    proc sql;
        create table _tlf_numgroups as
        select distinct SOCN,GROUPLABEL from _tlf_values;
        create table _tlf_numgrid as
        select g.*,t.COLID,t.DENOM,coalesce(s.N,0) as N,
               s.MEAN,s.SD,s.MEDIAN,s.Q1,s.Q3,s.MIN,s.MAX
        from _tlf_numgroups as g cross join &den as t
        left join _tlf_numstat as s on g.SOCN=s.SOCN and t.COLID=s.COLID
        order by SOCN,COLID;
    quit;
    %if &syserr>4 %then %do;
        %let _ok=0; %let _reason=SAS error building continuous summary grid; %return;
    %end;
    proc sql noprint;
        select count(*) into :bad trimmed from _tlf_numgrid
        where N>DENOM or N<0;
    quit;
    %if &bad>0 %then %do;
        %let _ok=0; %let _reason=Continuous n exceeds subject denominator;
        %return;
    %end;
    data qc.&_id.&suffix; set _tlf_numgrid; run;
    data _tlf_piece;
        set _tlf_numgrid;
        length TXTVar $1000 STATTYPE $12 VALUE $60 _a _b $20;
        ROWNUM=0; RTYPE=1; TXTVar=GROUPLABEL; STATTYPE='TEXT'; VALUE=' '; output;
        RTYPE=2;
        do ROWNUM=1 to 5;
            STATTYPE='CONT'; VALUE='NE';
            select(ROWNUM);
                when(1) do;
                    TXTVar="&_LineIndent1.n"; VALUE=put(N,6.);
                end;
                when(2) do;
                    TXTVar="&_LineIndent1.Mean (SD)";
                    if N>0 then do;
                        _a=put(MEAN,9.1);
                        if missing(SD) then _b='NE'; else _b=put(SD,9.2);
                        VALUE=strip(_a)||' ('||strip(_b)||')';
                    end;
                end;
                when(3) do;
                    TXTVar="&_LineIndent1.Median";
                    if N>0 then VALUE=put(MEDIAN,9.1);
                end;
                when(4) do;
                    TXTVar="&_LineIndent1.Q1, Q3";
                    if N>0 then VALUE=catx(', ',put(Q1,9.1),put(Q3,9.1));
                end;
                when(5) do;
                    TXTVar="&_LineIndent1.Min, Max";
                    if N>0 then VALUE=catx(', ',put(MIN,9.1),put(MAX,9.1));
                end;
                otherwise;
            end;
            output;
        end;
        keep SOCN ROWNUM RTYPE TXTVar STATTYPE VALUE COLID;
    run;
    proc sql noprint;
        select count(*) into :bad trimmed from _tlf_piece where index(VALUE,'*')>0;
    quit;
    %if &bad>0 %then %do;
        %let _ok=0; %let _reason=Numeric display width overflow - expand formats before reporting;
        %return;
    %end;
    proc append base=_tlf_cells
        data=_tlf_piece(keep=SOCN ROWNUM RTYPE COLID TXTVar STATTYPE VALUE);
    run;
%mend;
