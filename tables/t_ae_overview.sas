/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : t_ae_overview.sas
 Purpose   : Summarize subjects and events separately by adverse event criterion
 Input     : ADSL, ADAE
 Output    : RTF and QC datasets
**************************************************************************/
%macro T094;
    %begin(id=T094,stem=T094-TEAE-Overview,
        title=Overview of Treatment-Emergent Adverse Events,source=ADSL and ADAE);
    %ae_input;
    %if not &_ok %then %do; %mark(BLOCKED); %return; %end;
    data qc.T094selection;
        set _tlf_teae;
    run;
    data _tlf_shell;
        length TXTVar $1000;
        SOCN=1; RTYPE=0; SHOWSTAT=1;
        ROWNUM=1; TXTVar='Any TEAE'; output;
        ROWNUM=2; TXTVar='Serious TEAE'; output;
        ROWNUM=3; TXTVar='Non-serious TEAE'; output;
        ROWNUM=4; TXTVar='Seriousness not reported'; output;
        ROWNUM=5; TXTVar='Mild'; output;
        ROWNUM=6; TXTVar='Moderate'; output;
        ROWNUM=7; TXTVar='Severe'; output;
        ROWNUM=8; TXTVar='Other or missing severity'; output;
        ROWNUM=9; TXTVar='Recovered / resolved'; output;
        ROWNUM=10; TXTVar='Not recovered / not resolved'; output;
        ROWNUM=11; TXTVar='Fatal'; output;
        ROWNUM=12; TXTVar='Other or missing outcome'; output;
    run;
    data _tlf_members;
        set _tlf_teae;
        SOCN=1; COLID=_TRTID;
        ROWNUM=1; output;
        select (upcase(strip(AESER)));
            when ('Y') ROWNUM=2;
            when ('N') ROWNUM=3;
            otherwise ROWNUM=4;
        end;
        output;
        select (upcase(strip(AESEV)));
            when ('MILD') ROWNUM=5;
            when ('MODERATE') ROWNUM=6;
            when ('SEVERE') ROWNUM=7;
            otherwise ROWNUM=8;
        end;
        output;
        select (upcase(strip(AEOUT)));
            when ('RECOVERED/RESOLVED') ROWNUM=9;
            when ('NOT RECOVERED/NOT RESOLVED') ROWNUM=10;
            when ('FATAL') ROWNUM=11;
            otherwise ROWNUM=12;
        end;
        output;
        keep STUDYID USUBJID AESEQ COLID SOCN ROWNUM;
    run;
    %Incidence;
    %if not &_ok %then %do; %mark(BLOCKED); %return; %end;
    /* Event counts must precede subject-level deduplication. */
    proc sql;
        create table qc.T094events as
        select g.SOCN,g.ROWNUM,g.COLID,coalesce(e.m,0) as m
        from qc.T094counts as g left join
            (select SOCN,ROWNUM,COLID,count(*) as m from _tlf_expand
             group by SOCN,ROWNUM,COLID) as e
        on g.SOCN=e.SOCN and g.ROWNUM=e.ROWNUM and g.COLID=e.COLID
        order by g.SOCN,g.ROWNUM,g.COLID;
    quit;
    proc transpose data=qc.T094events out=_tlf_eventwide(drop=_name_) prefix=EV;
        by SOCN ROWNUM;
        id COLID;
        var m;
    run;
    %guard(Counting T094 events);
    %let RowLabel=TEAE Category;
    %let Bodyftnote1=%str(N = Safety subjects. n = Distinct subjects within each row. Percentages use the column N. m = Number of events.);
    %let Bodyftnote2=%str(TEAE: TRTEMFL = Y. Seriousness, severity and outcome use AESER, AESEV and AEOUT respectively.);
    %let Bodyftnote3=%str(A subject may occur in more than one category. Severity is reported per event, not as a subject maximum.);
    %Finish_Table;
%mend;

%macro overview_columns;
    %local i nlabel;
    %let nlabel=n (%);
    %if &_id=T023 or &_id=T027 or &_id=T095 or &_id=T097 or &_id=T102 %then %let nlabel=n/N (%);
    column PAGE_VAL SOCN ROWNUM RTYPE TXTVar
        %do i=1 %to &_NCOL;
            ("%superq(TRTSPAN&i)" COL&i EV&i)
        %end;
    ;
    define PAGE_VAL / order order=internal noprint;
    define SOCN / order order=internal noprint;
    define ROWNUM / order order=internal noprint;
    define RTYPE / display noprint;
    define TXTVar / display "&RowLabel"
        style(header)=[just=l asis=on borderbottomcolor=black borderbottomwidth=0.5pt]
        style(column)=[just=l cellwidth=30% asis=on];
    %do i=1 %to &_NCOL;
        define COL&i / display "&nlabel" style(column)=[just=c cellwidth=12% asis=on]
            style(header)=[borderbottomcolor=black borderbottomwidth=0.5pt];
        define EV&i / display 'm' style(column)=[just=c cellwidth=5%]
            style(header)=[borderbottomcolor=black borderbottomwidth=0.5pt];
    %end;
%mend;

%macro criterion_columns;
    %local TRTSPAN1 TRTSPAN2 TRTSPAN3 TRTSPAN4;
    %let TRTSPAN1=Serious (AESER);
    %let TRTSPAN2=Hospitalization (AESHOSP);
    %let TRTSPAN3=Life-threatening (AESLIFE);
    %let TRTSPAN4=Death (AESDTH);
    proc sql;
        create table _tlf_flags as
        select 1 as SOCN,c.COLID as ROWNUM,0 as RTYPE,
               catx(' ',d._TRTLBL,cats('(N=',d.DENOM,')')) as TXTVar length=1000,
               case c._item when "&TRTSPAN1" then 1 when "&TRTSPAN2" then 2
                            when "&TRTSPAN3" then 3 when "&TRTSPAN4" then 4 else . end as COLID,
               v.STATTYPE,v.VALUE,c.m
        from qc.T096counts as c inner join _tlf_den as d on c.COLID=d.COLID
        inner join _tlf_cells as v on c.SOCN=v.SOCN and c.ROWNUM=v.ROWNUM and c.COLID=v.COLID
        where c.RTYPE=2 order by c.COLID,c._item;
    quit;
    data _tlf_cells; set _tlf_flags(drop=m); run;
    proc transpose data=_tlf_flags out=_tlf_eventwide(drop=_name_) prefix=EV;
        by SOCN ROWNUM;
        id COLID;
        var m;
    run;
    %let RowLabel=Actual Treatment;
    %let Bodyftnote5=m = Number of TEAEs with the indicated flag set to Y.;
    %let Bodyftnote6=n = Distinct subjects with the flag. Percentages use the row safety N. Total is pooled independently.;
    %guard(Preparing T096 criterion columns);
    %Finish_Table(paired=Y);
%mend;

%macro event_t_ae_overview;
    %local panel label rule seed;
    %let seed=N;
    %let rule=TRTEMFL='Y';
    %if &id=T095 %then %do; %let label=TEAE Overview by Sex; %let panel=SEX; %end;
    %else %if &id=T096 %then %let label=Seriousness and Individual Criterion Flags for TEAEs;
    %else %if &id=T097 %then %do; %let label=TEAE Seriousness Flags by Age Group; %let panel=AGEGR1; %end;
    %else %if &id=T098 %then %do; %let label=Serious TEAEs by Severity and Outcome; %let rule=&rule and AESER='Y'; %end;
    %else %if &id=T099 %then %do; %let label=All Serious AEs by Treatment Emergence; %let rule=AESER='Y'; %end;
    %else %if &id=T100 %then %do; %let label=All Severe AEs by Treatment Emergence; %let rule=AESEV='SEVERE'; %end;
    %else %if &id=T101 %then %do; %let label=Severe TEAEs by Relationship and Outcome; %let rule=&rule and AESEV='SEVERE'; %end;
    %else %if &id=T102 %then %do; %let label=TEAE Overview by End of Study Status; %let panel=EOSSTT; %end;
    %else %if &id=T103 %then %do; %let label=Death Criterion AEs by Seriousness and Treatment Emergence; %let rule=AESDTH='Y'; %end;
    %else %if &id=T104 %then %let label=First and Any TEAE Onset by Time Window;
    %else %let label=TEAE Burden per Safety Subject;
    %event_begin(Event-Overview,&label,filter=&rule);
    %let RowLabel=Event Category;
    %let Bodyftnote1=Selection: &rule.. Rows may overlap. A blank TRTEMFL does not establish pretreatment onset.;
    %if &id=T105 %then %do;
        proc sql;
            create table _tlf_burden as
            select p.USUBJID,p._TRTID,count(s.AESEQ) as events from _tlf_pop as p
            left join _tlf_sel as s on p.USUBJID=s.USUBJID group by p.USUBJID,p._TRTID;
        quit;
        data _tlf_fact;
            %fact_vars;
            set _tlf_burden;
            _section='TEAEs per subject'; _m=events;
            _rank=1+(events>=1)+(events>=2)+(events>=5)+(events>=10);
            _item=scan('None|1|2-4|5-9|10 or more',_rank,'|');
        run;
        %let Bodyftnote1=Each safety subject is grouped once by TEAE count (TRTEMFL = Y). m sums the events in that group.;
    %end;
    %else %if &id=T104 %then %do;
        proc sql;
            create table _tlf_timed as
            select s.*,k.firstday from _tlf_sel as s inner join
              (select USUBJID,min(ASTDY) as firstday from _tlf_sel group by USUBJID) as k
            on s.USUBJID=k.USUBJID;
        quit;
        data _tlf_fact;
            %fact_vars;
            set _tlf_timed;
            if missing(ASTDY) or ASTDY<=0 then _rank=4;
            else _rank=1+(ASTDY>7)+(ASTDY>28);
            _item=scan('Days 1-7|Days 8-28|After Day 28|Other or unknown',_rank,'|');
            _section='Any onset'; output;
            if ASTDY=firstday then do; _ord=2; _section='First onset'; output; end;
        run;
        data _tlf_seed;
            length _panel $80 _section _item $200;
            _panel='All';
            do _ord=1 to 2;
                _section=ifc(_ord=1,'Any onset','First onset');
                do _rank=1 to 4;
                    _item=scan('Days 1-7|Days 8-28|After Day 28|Other or unknown',_rank,'|'); output;
                end;
            end;
        run;
        %let seed=Y;
        %let Bodyftnote2=First uses minimum known ASTDY. All events tied on that day count in m. Other includes nonpositive days.;
    %end;
    %else %do;
        data _tlf_fact;
            %fact_vars;
            set _tlf_sel;
            %if &id=T095 %then %do; _panel=_sex; %end;
            %if &id=T097 %then %do; _panel=_ageg; %end;
            %if &id=T102 %then %do; _panel=_status; %end;
            _section='Any selected event'; _item=' '; output;
            %if &id=T096 or &id=T097 %then %do;
                _section='Criterion set to Y'; _ord=2;
                if AESER='Y' then do; _item='Serious (AESER)'; output; end;
                if AESHOSP='Y' then do; _item='Hospitalization (AESHOSP)'; output; end;
                if AESLIFE='Y' then do; _item='Life-threatening (AESLIFE)'; output; end;
                if AESDTH='Y' then do; _item='Death (AESDTH)'; output; end;
            %end;
            %else %if &id=T099 or &id=T100 or &id=T103 %then %do;
                _ord=2; _section='Treatment emergence';
                _item=catx(' ','TRTEMFL:',coalescec(TRTEMFL,'[Blank]')); output;
                %if &id=T103 %then %do;
                    _ord=3; _section='Seriousness';
                    _item=catx(' ','AESER:',coalescec(AESER,'[Blank]')); output;
                    _ord=4; _section='Joint flag status';
                    _item=catx(' / ',cats('AESER=',coalescec(AESER,'[Blank]')),
                                     cats('TRTEMFL=',coalescec(TRTEMFL,'[Blank]'))); output;
                %end;
            %end;
            %else %do;
                %if &id=T095 or &id=T102 %then %do;
                    _ord=2; _section='Seriousness'; _item=coalescec(AESER,'[Missing]'); output;
                %end;
                %if &id=T101 %then %do;
                    _ord=3; _section='Relationship'; _item=coalescec(AEREL,'[Missing]'); output;
                %end;
                %else %do;
                    _ord=3; _section='Severity'; _item=coalescec(AESEV,'[Missing]'); output;
                %end;
                _ord=4; _section='Outcome'; _item=coalescec(AEOUT,'[Missing]'); output;
            %end;
        run;
        %if &id=T096 or &id=T097 %then %do;
            data _tlf_seed;
                length _panel $80 _section _item $200;
                set _tlf_pop;
                %if &id=T097 %then %do; _panel=AGEGR1; %end;
                %else %do; _panel='All'; %end;
                _section='Criterion set to Y'; _ord=2; _rank=1;
                _item='Serious (AESER)'; output;
                _item='Hospitalization (AESHOSP)'; output;
                _item='Life-threatening (AESLIFE)'; output;
                _item='Death (AESDTH)'; output;
            run;
            %let seed=Y;
            %let Bodyftnote2=Each flag is analyzed independently. No seriousness flag is derived from another criterion.;
        %end;
        %if &id=T102 %then %let Bodyftnote2=Study status does not indicate that an event led to withdrawal.;
    %end;
    %grouped_counts(panel=&panel,paired=Y,seed=&seed);
%mend;
