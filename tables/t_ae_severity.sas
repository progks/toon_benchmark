/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : t_ae_severity.sas
 Purpose   : Summarize severity by subject, event or onset window
 Input     : ADSL, ADAE
 Output    : RTF and QC datasets
**************************************************************************/
%macro event_t_ae_severity;
    %local panel rule label;
    %let rule=TRTEMFL='Y';
    %if &id=T052 %then %let label=Maximum TEAE Severity;
    %else %if &id=T053 %then %do; %let label=Maximum TEAE Severity by Sex; %let panel=SEX; %end;
    %else %if &id=T054 %then %do; %let label=Maximum TEAE Severity by Age Group; %let panel=AGEGR1; %end;
    %else %if &id=T055 %then %do;
        %let label=Maximum Severity of TEAEs Starting on Days 1 to 28;
        %let rule=&rule and 1<=ASTDY and ASTDY<=28;
    %end;
    %else %if &id=T056 %then %do;
        %let label=Maximum Severity of TEAEs Starting after Day 28; %let rule=&rule and ASTDY>28;
    %end;
    %else %if &id=T057 %then %do;
        %let label=Maximum Severity of TEAEs with POSSIBLE Relationship; %let rule=&rule and AEREL='POSSIBLE';
    %end;
    %else %if &id=T058 %then %do;
        %let label=Maximum Severity of TEAEs with PROBABLE Relationship; %let rule=&rule and AEREL='PROBABLE';
    %end;
    %else %if &id=T059 %then %do;
        %let label=Maximum Severity of Unresolved TEAEs; %let rule=&rule and AEOUT='NOT RECOVERED/NOT RESOLVED';
    %end;
    %else %if &id=T060 %then %do;
        %let label=Maximum Severity of Resolved TEAEs; %let rule=&rule and AEOUT='RECOVERED/RESOLVED';
    %end;
    %else %if &id=T061 %then %let label=Severity Distribution of Treatment-Emergent Events;
    %else %if &id=T062 %then %let label=Maximum Severity of New TEAEs on Each of Days 1 to 7;
    %else %if &id=T063 %then %let label=Severity at First TEAE Onset on Days 1 to 7;
    %else %if &id=T067 %then %let label=Maximum Severity of New TEAEs by Onset Window;
    %else %let label=Severity at First TEAE Onset by Onset Window;
    %event_begin(Severity,&label,filter=&rule);
    %let Bodyftnote1=TEAE = TRTEMFL set to Y. Highest known AESEV: severe above moderate above mild. Unknown if none is graded.;
    %if &id ge T062 %then %do;
        %severity_columns;
        %return;
    %end;
    %let RowLabel=Severity;
    %if &id=T061 %then %do;
        %let Bodyftnote1=One contribution per TEAE (TRTEMFL = Y) using the recorded AESEV. Repeat events are included.;
        data _tlf_fact;
            %fact_vars;
            set _tlf_sel;
            _section='Event severity'; _rank=coalesce(_sev,4);
            _item=coalescec(AESEV,'[Missing]');
        run;
        %grouped_counts(event=Y);
        %return;
    %end;
    proc sql;
        create table _tlf_maxsev as
        select p.USUBJID,p._TRTID,p.SEX,p.AGEGR1,
               case when count(s.AESEQ)=0 then 0 else coalesce(max(s._sev),4) end as grade
        from _tlf_pop as p left join _tlf_sel as s on s.USUBJID=p.USUBJID
        group by p.USUBJID,p._TRTID,p.SEX,p.AGEGR1;
    quit;
    data _tlf_fact;
        %fact_vars;
        set _tlf_maxsev;
        %if %length(&panel) %then %do; _panel=coalescec(&panel,'[Missing]'); %end;
        _section='Maximum severity'; _rank=grade+1;
        _item=scan('No qualifying TEAE|Mild|Moderate|Severe|Unknown',_rank,'|');
    run;
    proc sort data=_tlf_fact(keep=_panel _ord _section) out=_tlf_strata nodupkey; by _panel; run;
    data _tlf_seed;
        length _item $200;
        set _tlf_strata;
        do _rank=1 to 5;
            _item=scan('No qualifying TEAE|Mild|Moderate|Severe|Unknown',_rank,'|'); output;
        end;
    run;
    %let Bodyftnote2=Each safety subject contributes once. No qualifying TEAE refers only to the specified subset.;
    %let Bodyftnote3=Selection: &rule..;
    %grouped_counts(panel=&panel,seed=Y);
%mend;

%macro severity_columns;
    %local _NCOL _COLS TRTHDR1 TRTHDR2 TRTHDR3 TRTHDR4 TRTHDR5 TRTHDR6 TRTHDR7 i firstonly;
    %let firstonly=0;
    %if &id=T063 or &id=T068 %then %let firstonly=1;
    %if &id=T062 or &id=T063 %then %do;
        %let _NCOL=7;
        %do i=1 %to 7; %let TRTHDR&i=Day &i; %end;
    %end;
    %else %do;
        %let _NCOL=3;
        %let TRTHDR1=Days 1-7; %let TRTHDR2=Days 8-28; %let TRTHDR3=After Day 28;
    %end;
    %do i=1 %to &_NCOL; %let _COLS=&_COLS COL&i; %end;
    proc sort data=_tlf_sel(where=(not missing(ASTDY))) out=_tlf_onsets;
        by USUBJID ASTDY descending _sev;
    run;
    data _tlf_windows;
        set _tlf_onsets;
        by USUBJID;
        %if &firstonly %then %do; if first.USUBJID; %end;
        if ASTDY>=1;
        %if &_NCOL=7 %then %do; if ASTDY<=7; COLID=ASTDY; %end;
        %else %do; COLID=1+(ASTDY>7)+(ASTDY>28); %end;
    run;
    proc sql;
        create table _tlf_grade as
        select USUBJID,COLID,_TRTID,coalesce(max(_sev),4) as grade
        from _tlf_windows group by USUBJID,COLID,_TRTID;
    quit;
    data _tlf_calendar;
        length TXTVar $1000;
        set _tlf_den(rename=(COLID=SOCN));
        do COLID=1 to &_NCOL;
            RTYPE=1; ROWNUM=0; TXTVar=catx(' ',_TRTLBL,cats('(N=',DENOM,')')); output;
            RTYPE=2;
            do ROWNUM=1 to 4;
                TXTVar='  '||scan('Mild|Moderate|Severe|Unknown',ROWNUM,'|'); output;
            end;
        end;
    run;
    proc sql;
        create table qc.&id.calendar as
        select c.SOCN,c.ROWNUM,c.COLID,c.RTYPE,c.TXTVar,c.DENOM,count(g.USUBJID) as n
        from _tlf_calendar as c left join _tlf_grade as g
        on c.COLID=g.COLID and (c.SOCN=g._TRTID or c.SOCN=&_NTRT+1)
          and (c.ROWNUM=g.grade or c.ROWNUM=0)
        group by c.SOCN,c.ROWNUM,c.COLID,c.RTYPE,c.TXTVar,c.DENOM;
    quit;
    data _tlf_cells;
        length STATTYPE $12 VALUE $60;
        set qc.&id.calendar;
        STATTYPE='TEXT'; VALUE=strip(put(n,best12.));
        keep SOCN ROWNUM COLID RTYPE TXTVar STATTYPE VALUE;
    run;
    %let RowLabel=Actual Treatment / Severity;
    %let SpanLabel=Subjects with qualifying onset (n);
    %let Bodyftnote2=Treatment rows show subjects with any qualifying onset. N is the safety population. These are not diary data.;
    %if &firstonly %then %let Bodyftnote3=Earliest known ASTDY across all TEAEs before window restriction. Same-day ties use highest severity.;
    %else %let Bodyftnote3=Each subject is counted once per column at the highest severity among new onsets in that column.;
    %let Bodyftnote4=Only positive known onset days within displayed windows contribute. Events continuing from prior days are not counted.;
    %event_calendar_checks;
    %Finish_Table;
%mend;
