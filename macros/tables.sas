/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : tables.sas
 Purpose   : Format, paginate and render tables
**************************************************************************/
%macro Align_Dec(InDS=,AVALC=);
    %local i v cw pw nr;
    data &InDS._ALG; set &InDS; run;
    proc sql noprint;
        select count(*) into :nr trimmed from &InDS where STATTYPE='NPCT';
    quit;
    %if &nr=0 %then %return;
    %do i=1 %to %sysfunc(countw(&AVALC));
        %let v=%scan(&AVALC,&i);
        proc sql noprint;
            select max(lengthn(strip(scan(&v,1,'(')))),
                   max(lengthn(compress(scan(scan(&v,2,'('),1,')'),'% ')))
            into :cw trimmed,:pw trimmed from &InDS._ALG where STATTYPE='NPCT';
        quit;
        data &InDS._ALG;
            set &InDS._ALG;
            length _acount _apct $30;
            if STATTYPE='NPCT' then do;
                _acount=strip(scan(&v,1,'('));
                _apct=compress(scan(scan(&v,2,'('),1,')'),'% ');
                &v=' ';
                substr(&v,&cw-lengthn(_acount)+1,lengthn(_acount))=_acount;
                substr(&v,&cw+1,2)=' (';
                substr(&v,&cw+3+&pw-lengthn(_apct),lengthn(_apct))=_apct;
                substr(&v,&cw+3+&pw,2)='%)';
            end;
            drop _acount _apct;
        run;
    %end;
%mend;

%macro Page_Num(InDS=,OutDS=,mxlnpg=18,wrapchars=48,statwidth=);
    %local statwrap;
    %if %length(&statwidth) %then %let statwrap=&statwidth;
    %else %let statwrap=%sysfunc(max(10,%sysfunc(floor(%sysevalf(64/&_NCOL.)))));
    data _tlf_pagein;
        set &InDS;
        array _cell[&_NCOL.] $60 &_COLS.;
        _ROWCOST=max(1,ceil(lengthn(TXTVar)/&wrapchars.));
        do _i=1 to dim(_cell);
            _ROWCOST=max(_ROWCOST,ceil(lengthn(_cell[_i])/&statwrap.));
        end;
        drop _i;
    run;
    proc sql;
        create table _tlf_pagecost as
        select SOCN,sum(_ROWCOST)+1 as GRPCOST,
               sum(case when ROWNUM in (0,1) then _ROWCOST else 0 end)+1 as STARTCOST
        from _tlf_pagein group by SOCN;
    quit;
    proc sort data=_tlf_pagein; by SOCN ROWNUM; run;
    proc sort data=_tlf_pagecost; by SOCN; run;
    data &OutDS;
        length _hdrtxt _savedtxt $1000 _hdrstat _savedstat $12;
        array _cell[&_NCOL.] $60 &_COLS.;
        array _head[&_NCOL.] $60 _hdr1-_hdr&_NCOL.;
        array _save[&_NCOL.] $60 _sav1-_sav&_NCOL.;
        retain PAGE_VAL 1 _used 0 _hdrtxt _hdrord _hdrstat _hdrcost _hdr1-_hdr&_NCOL.;
        merge _tlf_pagein(in=a) _tlf_pagecost;
        by SOCN;
        if a;
        CONTINUED=0;
        if first.SOCN then do;
            _hdrtxt=' ';
            /* An oversized SOC can start here if its heading and first PT fit. */
            if RTYPE=1 and GRPCOST>&mxlnpg. then GRPCOST=STARTCOST;
            if _used>0 and _used+GRPCOST>&mxlnpg. then do;
                PAGE_VAL+1; _used=0;
            end;
            _used+1;
        end;
        if RTYPE=1 then do;
            _hdrtxt=TXTVar; _hdrord=ROWNUM; _hdrstat=STATTYPE; _hdrcost=_ROWCOST;
            do _i=1 to dim(_cell); _head[_i]=_cell[_i]; end;
        end;
        if _used+_ROWCOST>&mxlnpg. then do;
            PAGE_VAL+1; _used=1;
            if RTYPE=2 and not missing(_hdrtxt) then do;
                _savedtxt=TXTVar; _savedtype=RTYPE; _savedord=ROWNUM; _savedstat=STATTYPE;
                do _i=1 to dim(_cell); _save[_i]=_cell[_i]; end;
                TXTVar=trim(_hdrtxt)||' (continued)'; ROWNUM=_hdrord;
                RTYPE=1; STATTYPE=_hdrstat; CONTINUED=1;
                do _i=1 to dim(_cell); _cell[_i]=_head[_i]; end;
                output;
                _used+max(_hdrcost,ceil(lengthn(TXTVar)/&wrapchars.));
                TXTVar=_savedtxt; RTYPE=_savedtype; ROWNUM=_savedord; STATTYPE=_savedstat;
                CONTINUED=0;
                do _i=1 to dim(_cell); _cell[_i]=_save[_i]; end;
            end;
        end;
        if _used+_ROWCOST>&mxlnpg. then do;
            putlog 'ERROR: A row exceeds configured page capacity: ' TXTVar=;
            call symputx('_ok',0,'G');
            call symputx('_reason','Single display row exceeds page budget','G');
            stop;
        end;
        output;
        _used+_ROWCOST;
        keep PAGE_VAL SOCN ROWNUM RTYPE TXTVar STATTYPE CONTINUED &_COLS.;
    run;
    proc sort data=&OutDS; by PAGE_VAL SOCN ROWNUM; run;
%mend;

%macro contentsetting;
    %local i colwidth;
    %let colwidth=%sysevalf(57/&_NCOL.);
    column PAGE_VAL SOCN ROWNUM RTYPE TXTVar
      ("&SpanLabel." &_COLS.);
    define PAGE_VAL / order order=internal noprint;
    define SOCN / order order=internal noprint;
    define ROWNUM / order order=internal noprint;
    define RTYPE / display noprint;
    define TXTVar / display "&RowLabel."
        style(header)=[just=l asis=on borderbottomcolor=black borderbottomwidth=0.5pt]
        style(column)=[just=l cellwidth=42% asis=on];
    %do i=1 %to &_NCOL.;
        define COL&i / display "%superq(TRTHDR&i)"
            style(header)=[borderbottomcolor=black borderbottomwidth=0.5pt]
            style(column)=[just=c cellwidth=&colwidth.% asis=on];
    %end;
%mend;

%macro Finish_Table(paired=N);
    %local nr dup rc i;
    %if not &_ok %then %do; %mark(BLOCKED); %return; %end;
    %nobs(_tlf_cells,nr);
    %if not &_ok %then %do; %mark(BLOCKED); %return; %end;
    %if &nr=0 %then %do;
        %let _empty=1;
        %let paired=N;
        data _tlf_cells;
            length SOCN ROWNUM RTYPE COLID 8 TXTVar $1000 STATTYPE $12 VALUE $60;
            SOCN=1; ROWNUM=1; RTYPE=0; TXTVar='No qualifying analysis records';
            STATTYPE='TEXT'; VALUE=' ';
            do COLID=1 to &_NCOL.; output; end;
        run;
    %end;
    proc sql noprint;
        select count(*) into :dup trimmed from
          (select SOCN,ROWNUM,COLID,count(*) as NR from _tlf_cells
           group by SOCN,ROWNUM,COLID having calculated NR>1);
    quit;
    %if &dup>0 %then %do;
        %let _reason=Duplicate printable row/column keys; %mark(BLOCKED); %return;
    %end;
    data qc.&_id.cells; set _tlf_cells; run;
    proc sort data=_tlf_cells; by SOCN ROWNUM RTYPE TXTVar STATTYPE COLID; run;
    proc transpose data=_tlf_cells out=_tlf_wide(drop=_name_) prefix=COL;
        by SOCN ROWNUM RTYPE TXTVar STATTYPE;
        id COLID;
        var VALUE;
    run;
    %if &syserr>4 or not %sysfunc(exist(work._tlf_wide)) %then %do;
        %let _reason=SAS error transposing printable table cells; %mark(FAILED); %return;
    %end;
    %Align_Dec(InDS=_tlf_wide,AVALC=&_COLS.);
    %if &paired=Y %then %do;
        %Page_Num(InDS=_tlf_wide_ALG,OutDS=_tlf_final,mxlnpg=&TableLines.,wrapchars=34,statwidth=12);
    %end;
    %else %do;
        %Page_Num(InDS=_tlf_wide_ALG,OutDS=_tlf_final,mxlnpg=&TableLines.,wrapchars=48);
    %end;
    %if not &_ok %then %do; %mark(BLOCKED); %return; %end;
    %if &_id=T094 %then %do;
        %let paired=Y;
        data qc.&_id.print;
            merge _tlf_final _tlf_eventwide;
            by SOCN ROWNUM;
        run;
    %end;
    %else %if &paired=Y %then %do;
        /* Repeated headings on later pages can reset ROWNUM within a SOC. */
        proc sql;
            create table qc.&_id.print as select f.*
            %do i=1 %to &_NCOL; ,e.EV&i %end;
            from _tlf_final as f left join _tlf_eventwide as e
            on f.SOCN=e.SOCN and f.ROWNUM=e.ROWNUM
            order by f.PAGE_VAL,f.SOCN,f.ROWNUM;
        quit;
    %end;
    %else %do;
        data qc.&_id.print; set _tlf_final; run;
    %end;
    %RTF_Setup(type=RTF);
    %start_report;
        %if &paired=Y %then %do; %overview_columns; %end;
        %else %do; %contentsetting; %end;
        compute before SOCN;
            line @1 ' ';
        endcomp;
        compute after PAGE_VAL / style=[bordertopcolor=black bordertopwidth=0.5pt];
            line @1 ' ';
        endcomp;
        break after PAGE_VAL / page;
    run;
    %let rc=&syserr;
    %Close_RTF;
    %if &rc>4 or not %sysfunc(fileexist(&_OutRTF.)) %then %do;
        %let _reason=RTF missing or PROC REPORT returned SAS error status &rc; %mark(FAILED);
    %end;
    %else %if &_empty %then %do;
        %let _reason=No qualifying records - explicit no-data report; %mark(GENERATED-EMPTY);
    %end;
    %else %do;
        %let _reason=RTF generated - physical layout and statistical QC still required;
        %mark(GENERATED);
    %end;
%mend;
