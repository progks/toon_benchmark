/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : t_ae_time.sas
 Purpose   : Summarize event duration and first treatment-emergent onset
 Input     : ADSL, ADAE
 Output    : RTF and QC datasets
**************************************************************************/
%macro event_t_ae_time;
    %local group label rule unit units bad;
    %let rule=TRTEMFL='Y';
    %if &id=T036 or &id=T043 %then %do; %let group=AEBODSYS; %let label=System Organ Class; %end;
    %else %if &id=T037 or &id=T045 %then %do; %let group=AESEV; %let label=Severity; %end;
    %else %if &id=T038 %then %do; %let group=AEOUT; %let label=Outcome; %end;
    %else %if &id=T040 or &id=T044 %then %do; %let group=AEREL; %let label=Relationship; %end;
    %if &id=T039 %then %do;
        %event_begin(Longest-Duration,Maximum Known TEAE Duration per Affected Subject,filter=&rule);
    %end;
    %else %if &id=T041 %then %do;
        %event_begin(First-TEAE,Time to First TEAE,filter=&rule);
    %end;
    %else %if &id=T042 %then %do;
        %event_begin(First-Severe,Time to First Severe TEAE,filter=&rule and AESEV='SEVERE');
    %end;
    %else %if &id ge T043 %then %do;
        %event_begin(First-Onset,Time to First TEAE within &label,filter=&rule);
    %end;
    %else %do;
        %event_begin(Event-Duration,TEAE Duration by &label,filter=&rule);
    %end;
    %if &id le T040 %then %do;
        proc sql noprint;
            select count(distinct _unit),max(_unit),count(*)-count(_unit)
            into :units trimmed,:unit trimmed,:bad trimmed from _tlf_sel where not missing(ADURN);
        quit;
        %if &units ne 1 or &bad %then %do;
            %fatal(&id requires exactly one nonblank ADURU across known durations.);
        %end;
        %if &id=T039 %then %do;
            proc sql;
                create table _tlf_metric as
                select USUBJID,_TRTID,'Maximum known duration' as measure,1 as ord,
                       max(ADURN) as result,0 as unavailable from _tlf_sel group by USUBJID,_TRTID;
            quit;
            %let RowLabel=Subject Statistic;
            %let Bodyftnote1=One maximum of known durations per subject with a TEAE. Missing if no duration is known for that subject.;
        %end;
        %else %do;
            data _tlf_metric;
                length measure $200;
                set _tlf_sel;
                measure=coalescec(&group,'[Missing]'); ord=1; result=ADURN; unavailable=0;
            run;
            %let RowLabel=&label / Event Statistic;
            %let Bodyftnote1=The analysis unit is an event. Multiple TEAEs per subject are retained. Column N counts safety subjects.;
        %end;
        %let Bodyftnote2=TEAE = TRTEMFL set to Y. Duration uses ADURN in &unit (ADURU). Missing duration does not imply ongoing.;
        %event_numeric;
    %end;
    %else %do;
        %if not %length(&group) %then %let group='First qualifying onset';
        proc sql;
            create table _tlf_first as
            select USUBJID,_TRTID,coalescec(&group,'[Missing]') as _section length=200,
                   min(ASTDY) as day from _tlf_sel group by USUBJID,_TRTID,calculated _section;
        quit;
        data _tlf_fact;
            %fact_vars;
            set _tlf_first;
            _item=' '; output;
            if missing(day) then _rank=7;
            else if day<=0 then _rank=6;
            else if day<=7 then _rank=1;
            else if day<=28 then _rank=2;
            else if day<=84 then _rank=3;
            else if day<=168 then _rank=4;
            else _rank=5;
            %week_label;
            output;
        run;
        proc sort data=_tlf_first(keep=_section) out=_tlf_sections nodupkey; by _section; run;
        data _tlf_seed;
            length _panel $80 _item $200;
            set _tlf_sections;
            _ord=1; _panel='All';
            do _rank=1 to 7; %week_label; output; end;
        run;
        %let RowLabel=First Onset / Analysis Day;
        %let Bodyftnote1=Earliest known ASTDY per subject within category. Unknown if all onset days are missing. TRTEMFL = Y.;
        %let Bodyftnote2=Each subject contributes to one time band per category and may appear in multiple categories.;
        %grouped_counts(seed=Y);
    %end;
%mend;

%macro week_label;
    _item=scan('Week 1 (1-7)|Weeks 2-4 (8-28)|Weeks 5-12 (29-84)|Weeks 13-24 (85-168)|After Week 24 (>168)|Nonpositive|Unknown',
               _rank,'|');
%mend;
