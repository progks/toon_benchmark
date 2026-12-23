/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : t_exposure.sas
 Purpose   : Summarize dose adjustments and exposure parameters
 Input     : ADSL, ADEX
 Output    : RTF and QC datasets
**************************************************************************/
%macro event_t_exposure;
    %if &id=T018 %then %do;
        %event_begin(Dose-Adjustment-Flags,Overall Dose Adjustment Flags,
            filter=PARAMCD in ('TADJ','TADJAE'));
        %ex_unique;
        data _tlf_fact;
            %fact_vars;
            set _tlf_sel;
            if PARAMCD='TADJ' then _section='Dose adjusted during study';
            else do; _ord=2; _section='Adjusted due to AE during study'; end;
            _item=coalescec(AVALC,'[Unknown - blank]');
        run;
        %let RowLabel=Study Flag / Recorded Value;
        %let Bodyftnote1=AVALC for TADJ and TADJAE is shown as recorded. A blank is unknown and does not mean no adjustment.;
        %grouped_counts;
    %end;
    %else %do;
        %if &id=T020 %then %do;
            %event_begin(Overall-Exposure,Overall Dose and Treatment Duration,
                filter=PARAMCD in ('TDOSE','TPDOSE','TDURD','TDOSINT'));
        %end;
        %else %do;
            %event_begin(Period-Exposure,Dose and Treatment Duration in Weeks 2 to 24,
                filter=PARAMCD in ('PAVDDSE','PDURD','PDOSINT'));
        %end;
        %ex_unique;
        proc sql;
            create table _tlf_metric as
            select p.USUBJID,p._TRTID,k.PARAM as measure,k.PARAMN as ord,s.AVAL as result,
                   missing(s.USUBJID) as unavailable,k.PARAMCD
            from _tlf_pop as p cross join
              (select distinct PARAMCD,PARAM,PARAMN from _tlf_sel) as k
            left join _tlf_sel as s on p.USUBJID=s.USUBJID and k.PARAMCD=s.PARAMCD;
        quit;
        %let RowLabel=Exposure Measure / Statistic;
        %let Bodyftnote1=One AVAL per subject and parameter. Parameter labels supply the units. Intensity is not recalculated.;
        %let Bodyftnote2=No parameter record and missing AVAL on an existing record are separate. Neither is treated as zero.;
        %event_numeric;
    %end;
%mend;

%macro ex_unique;
    %local duplicates;
    proc sql noprint;
        select count(*) into :duplicates trimmed from
           (select USUBJID,PARAMCD,count(*) as nr from _tlf_sel
            group by USUBJID,PARAMCD having calculated nr>1);
    quit;
    %if &duplicates %then %do; %fatal(&id has multiple exposure records per subject and parameter.); %end;
%mend;
