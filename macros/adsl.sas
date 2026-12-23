/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : adsl.sas
 Purpose   : Build report-specific subject populations and denominators
**************************************************************************/
/* Keep each report's population and headers local; the default is safety/actual. */
%macro adsl_table(id=,stem=,title=,population=,filter=,arm=,chars=,nums=,build=);
    %local _NCOL _COLS TRTHDR1 TRTHDR2 TRTHDR3 TRTHDR4 TRTHDR5
           pop den i n groups;
    %begin(id=&id,stem=&id.-&stem,title=&title,source=ADSL,actual=N);
    %let Bodytitle2=&population;
    %let pop=qc.&id.pop;
    %let den=qc.&id.den;
    %check(ds=adam.adsl,chars=&arm &chars,nums=&nums);
    %if not &_ok %then %do; %mark(BLOCKED); %return; %end;
    data _tlf_adsl;
        length _TRTLBL $1000;
        set adam.adsl;
        %if %length(%superq(filter)) %then %do;
            if &filter;
        %end;
        %if %length(&arm) %then %do;
            _TRTLBL=coalescec(strip(&arm),'[Missing]');
        %end;
        %else %do;
            _TRTLBL='Total';
        %end;
        keep STUDYID USUBJID _TRTLBL &arm &chars &nums;
    run;
    proc sql noprint;
        create table _tlf_arms as
        select _TRTLBL,count(*) as DENOM from _tlf_adsl group by _TRTLBL order by _TRTLBL;
        select count(*),sum(DENOM) into :groups trimmed,:n trimmed from _tlf_arms;
    quit;
    %guard(Selecting &id population);
    %if &groups=0 or &groups>4 %then %do;
        %let _reason=Expected a nonempty reference population with at most four groups;
        %mark(BLOCKED); %return;
    %end;
    %let _NCOL=&groups;
    %if %length(&arm) %then %let _NCOL=%eval(&groups+1);
    %let _COLS=;
    %do i=1 %to &_NCOL;
        %let _COLS=&_COLS COL&i;
    %end;
    data &den;
        set _tlf_arms end=last;
        COLID=_n_; output;
        %if %length(&arm) %then %do;
            if last then do;
                COLID=&_NCOL; _TRTLBL='Total'; DENOM=&n; output;
            end;
        %end;
    run;
    data _null_;
        set &den;
        call symputx(cats('TRTHDR',COLID),cats(_TRTLBL,'#(N=',DENOM,')'),'F');
    run;
    proc sql;
        create table &pop as
        select a.*,d.COLID as _TRTID from _tlf_adsl as a inner join &den as d
        on a._TRTLBL=d._TRTLBL and d.COLID<=&groups;
    quit;
    %guard(Building &id denominators);
    %let RowLabel=Characteristic;
    %let SpanLabel=Subjects - n (%);
    %if "&arm"="TRT01P" %then %let Bodyftnote1=Columns use planned treatment (TRT01P).;
    %else %if "&arm"="TRT01A" %then %let Bodyftnote1=Columns use actual treatment (TRT01A).;
    %else %let Bodyftnote1=N = Subjects in the stated population.;
    %&build;
    %guard(Building &id rows);
    %Finish_Table;
%mend;

%macro adsl_row(num,label,condition=);
    ROWNUM=&num;
    TXTVar="&label";
    if _n_=1 then output _tlf_shell;
    if &condition then output _tlf_members;
%mend;

%macro adsl_indicators;
    data _tlf_shell(keep=SOCN ROWNUM TXTVar RTYPE SHOWSTAT)
         _tlf_members(keep=STUDYID USUBJID COLID SOCN ROWNUM);
        length TXTVar $1000;
        set &pop;
        SOCN=1; RTYPE=0; SHOWSTAT=1; COLID=_TRTID;
        %indicator_rows;
    run;
    %guard(Constructing &_id indicator rows);
    %Incidence(den=&den);
%mend;

/* For row-specific denominators a zero-sized stratum has no percentage. */
%macro adsl_ratios;
    data _tlf_cells;
        length STATTYPE $12 VALUE $60;
        set qc.&_id.counts;
        STATTYPE='RATIO';
        if missing(N) or missing(DENOM) or N<0 or DENOM<N then do;
            call symputx('_ok',0,'G');
            call symputx('_reason','Missing or inconsistent row counts','G');
            stop;
        end;
        if RTYPE=1 and "&_id" in ('T014','T016') then VALUE=cats('N=',DENOM);
        else if DENOM=0 then VALUE='0/0 (NE)';
        else VALUE=catx(' ',cats(N,'/',DENOM),cats('(',put(100*N/DENOM,6.1),'%)'));
        keep SOCN ROWNUM RTYPE TXTVar STATTYPE COLID VALUE;
    run;
    %let SpanLabel=Subjects - n/N (%);
%mend;
