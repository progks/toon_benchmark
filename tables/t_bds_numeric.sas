/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : t_bds_numeric.sas
 Purpose   : Summarize numeric endpoints by parameter, time and treatment
 Input     : ADSL, ADAB, ADEG, ADPC, ADPP, ADVS
 Output    : RTF and QC datasets
**************************************************************************/
%macro measure_t_bds_numeric;
    %local layout nseries;
    %let layout=ARM;
    %let nseries=1;
    %if &id=T004 %then %do;
        %measure_begin(Baseline-Pressure,Baseline Blood Pressure and Pulse by Position,
                  params=SYSBP DIABP PULSE,filter=ABLFL='Y');
        %let Bodyftnote1=Baseline is defined by ABLFL = Y regardless of visit. Panels use BASETYPE and ATPT.;
    %end;
    %else %if &id=T034 or &id=T035 %then %do;
        %let layout=CHANGE;
        %let nseries=2;
        %if &id=T034 %then %do;
            %measure_begin(Hemodynamics,Hemodynamic Measurements and Changes by Position and Visit,
                params=SYSBP DIABP MAP PULSE,filter=missing(DTYPE) and AVISIT=:'Week ');
        %end;
        %else %do;
            %measure_begin(Anthropometry,Weight Temperature and Body Indices by Visit,
                params=WEIGHT TEMP BMI BSA,filter=missing(DTYPE) and AVISIT=:'Week ');
        %end;
        %let Bodyftnote1=Scheduled weeks with blank DTYPE. AVAL and CHG are summarized separately using recorded values.;
        %let Bodyftnote2=CHG is relative to the source baseline for the same parameter and time point. No imputation.;
    %end;
    %else %if &id=T064 or &id=T065 %then %do;
        %let layout=AXIS;
        %if &id=T064 %then %do;
            %measure_begin(BP-Visits,Blood Pressure by Position across Visits,params=SYSBP DIABP,
                filter=missing(DTYPE) and (ABLFL='Y' or AVISIT=:'Week '));
            %let Bodyftnote1=Baseline uses ABLFL = Y. Scheduled weeks use non-average position measurements. No LOV rows.;
        %end;
        %else %do;
            %measure_begin(ECG-Visits,ECG Intervals by Analysis Time Point across Visits,
                params=QT QTCFR QTCBR,filter=missing(DTYPE) and not missing(ATPT) and not missing(AVISIT));
            %let Bodyftnote1=Individual analysis time points at named visits only. Visit averages are excluded.;
        %end;
    %end;
    %else %if &id=T066 %then %do;
        %let layout=AXIS;
        %measure_begin(Concentrations,Postdose Xanomeline Concentrations by Specimen and Day,params=XAN,
            filter=ANL02FL='Y' and missing(DTYPE) and index(upcase(ATPT),'POST-DOSE')>0);
        %let Bodyftnote1=Original postdose records (ANL02FL = Y). No COPY or HALFLLOQ records. No replacement of missing AVAL.;
        %let Bodyftnote2=See L026 for source results and quantitation limits. Counts include samples without numeric concentration.;
    %end;
    %else %if &domain=ADAB %then %do;
        %if &id=T113 %then %do;
            %measure_begin(ADA-Onset,Time to Onset of Anti-Drug Antibodies,params=TIMADA1);
        %end;
        %else %if &id=T114 %then %do;
            %measure_begin(ADA-Duration,Duration of Anti-Drug Antibodies,params=ADADUR1);
        %end;
        %else %if &id=T119 %then %do;
            %measure_begin(ADA-Titer,Binding Antibody Titer by Visit,params=BABXANOM);
        %end;
        %else %if &id=T126 %then %do;
            %measure_begin(Titer-Sex,Binding Antibody Titer by Visit and Sex,params=BABXANOM);
        %end;
        %else %do;
            %measure_begin(Titer-Age,Binding Antibody Titer by Visit and Age Group,params=BABXANOM);
        %end;
        %let Bodyftnote1=Original scale. Missing AVAL is not zero. MRT and non-MRT records are distinguished for titer analyses.;
        %let Bodyftnote2=Header N is the safety population. Counts within a panel refer only to subjects with parameter records.;
    %end;
    %else %do;
        %if &id=T120 %then %do;
            %measure_begin(PK-Peak,Peak Concentration and Time to Peak,params=CMAX TMAX);
        %end;
        %else %if &id=T122 %then %do;
            %measure_begin(PK-Terminal,Terminal Elimination Parameters,params=LAMZ LAMZHL LAMZNPT);
        %end;
        %else %do;
            %measure_begin(PK-Area,Day 1 Plasma PK Parameters by Subject,params=AUCLST AUCALL CLST);
            %t121_subjects;
            %if &pending121 %then %return;
            %measure_reference;
        %end;
        %if &id=T121 %then %do;
            %let Bodyftnote1=One value per subject and parameter. Repeats identical in all selected PK fields except SRCSEQ count once.;
            %let Bodyftnote4=Sampling intervals cannot be distinguished in ADPP. This summary is not interval-specific.;
        %end;
        %else %do;
            %measure_unique(ds=_tlf_sel,by=USUBJID PARAMCD SRCSEQ,required=SRCSEQ);
            %let Bodyftnote1=ADPP records by specimen / visit / original PPCAT and PARCAT1. No sampling windows inferred from sequence.;
        %end;
        %let Bodyftnote2=Header N is safety N. n counts observed PK values. A subject without a parameter record is not a zero.;
    %end;
    data _tlf_measure;
        length measure $300 period $80;
        %if &id=T121 %then %do; set qc.T121analysis; %end;
        %else %do; set _tlf_sel; %end;
        axis=1; period='Overall';
        %if &domain=ADVS or &domain=ADEG %then %do;
            measure=catx(' / ',PARAM,ATPT);
            %if &id=T004 %then %do; measure=catx(' / ',PARAM,BASETYPE,ATPT); %end;
            %else %do;
                axis=AVISITN; period=AVISIT;
                %if &id=T064 %then %do;
                    if ABLFL='Y' then do; axis=-1; period='Baseline'; end;
                %end;
            %end;
        %end;
        %else %if &domain=ADPC %then %do;
            measure=catx(' / ',PCSPEC,AVISIT,AVALU);
            axis=ATPTN; period=ATPT;
        %end;
        %else %if &id=T121 %then %do;
            measure=catx(' / ',PARAMCD,PPTEST,AVALU);
        %end;
        %else %if &domain=ADPP %then %do;
            measure=catx(' / ',PARAMCD,PPTEST,AVALU,PPSPEC,AVISIT,PPCAT,PARCAT1);
        %end;
        %else %do;
            if PARAMCD='BABXANOM' then do;
                axis=AVISITN; period=AVISIT;
                measure=catx(' / ','Binding titer',coalescec(DTYPE,'No DTYPE')
                    %if &id=T126 %then %do; ,cats('Sex: ',_sex) %end;
                    %if &id=T127 %then %do; ,cats('Age: ',_ageg) %end;
                );
                if not missing(AVAL) and upcase(AVALU) ne 'TITER' then do;
                    putlog 'ERROR: Unexpected titer unit ' AVALU=; abort cancel;
                end;
            end;
            else do;
                measure=catx(' / ',PARAMCD,'Weeks');
                if not missing(AVAL) and upcase(AVALU) ne 'WEEKS' then do;
                    putlog 'ERROR: Unexpected ADA time unit ' AVALU=; abort cancel;
                end;
            end;
        %end;
        if cmiss(measure,axis,period) then do;
            putlog 'ERROR: Incomplete measurement axis for ' PARAMCD=; abort cancel;
        end;
    run;
    %measure_unique(ds=_tlf_measure,by=USUBJID measure axis period);
    data _tlf_observations;
        set _tlf_measure;
        do armid=_TRTID,&_NCOL;
            series=1; reading=AVAL; output;
            %if &layout=CHANGE %then %do; series=2; reading=CHG; output; %end;
        end;
        keep measure axis period armid series reading;
    run;
    proc means data=_tlf_observations nway noprint vardef=df qntldef=5;
        class measure axis period armid series;
        var reading;
        output out=_tlf_est n=n nmiss=nm mean=av std=sd median=med q1=q1 q3=q3 min=lo max=hi;
    run;
    proc sort data=_tlf_est(keep=measure axis period) out=_tlf_axes nodupkey; by measure axis period; run;
    data _tlf_slots;
        set _tlf_axes;
        by measure;
        if first.measure then slot=0;
        slot+1;
        band=ceil(slot/4); pos=mod(slot-1,4)+1;
        do series=1 to &nseries; output; end;
    run;
    proc sql;
        create table qc.&id.stats as
        select a.*,d.COLID as armid,d._TRTLBL,coalesce(e.n,0) as n,coalesce(e.nm,0) as nm,
            e.av,e.sd,e.med,e.q1,e.q3,e.lo,e.hi
        from _tlf_slots as a cross join _tlf_den as d left join _tlf_est as e
        on a.measure=e.measure and a.axis=e.axis and a.period=e.period and a.series=e.series and d.COLID=e.armid;
    quit;
    %guard(Summarizing &id);
    %measure_stat_checks;
    %measure_numeric_layout;
%mend;

%macro t121_subjects;
    %local bad;
    data qc.T121source;
        set _tlf_sel;
    run;
    /* Keep distinct PK profiles, never select a value by sequence order. */
    proc sort data=qc.T121source(drop=SRCSEQ) out=_tlf_profiles nodupkey;
        by _all_;
    run;
    proc sql noprint;
        create table qc.T121issues as
        select r.*,p.profiles
        from (select STUDYID,USUBJID,PARAMCD,count(*) as records,count(distinct SRCSEQ) as sequences,
                     sum(AVISIT ne 'Day 1' or PPSPEC ne 'PLASMA' or missing(AVALU) or missing(AVAL)) as invalid
              from qc.T121source group by STUDYID,USUBJID,PARAMCD) as r
        left join (select STUDYID,USUBJID,PARAMCD,count(*) as profiles from _tlf_profiles
                   group by STUDYID,USUBJID,PARAMCD) as p
          on r.STUDYID=p.STUDYID and r.USUBJID=p.USUBJID and r.PARAMCD=p.PARAMCD
        where p.profiles ne 1 or r.sequences ne r.records or r.invalid>0;
        select count(*) into :bad trimmed from qc.T121issues;
    quit;
    %guard(Checking T121 subject and parameter consistency);
    %if &bad %then %do;
        %let pending121=1;
        %let _reason=Conflicting or invalid PK records in &bad subject-parameter groups. See QC.T121issues and QC.T121source.;
        %put WARNING: [Dummy183] T121 %superq(_reason);
        %mark(BLOCKED);
        %return;
    %end;
    data qc.T121analysis;
        set _tlf_profiles;
    run;
    %guard(Preparing T121 subject-level values);
%mend;

%macro measure_numeric_layout;
    %local sortkey lastkey;
    %if &layout=CHANGE %then %do;
        %let sortkey=measure axis period armid series; %let lastkey=armid;
    %end;
    %else %if &layout=AXIS %then %do;
        %let sortkey=measure armid band pos; %let lastkey=band;
    %end;
    %else %do;
        %let sortkey=measure axis period armid; %let lastkey=period;
    %end;
    proc sort data=qc.&id.stats out=_tlf_display; by &sortkey; run;
    data _tlf_cells;
        length TXTVar $1000 STATTYPE $12 VALUE $60;
        set _tlf_display;
        by &sortkey;
        if first.&lastkey then SOCN+1;
        STATTYPE='TEXT'; RTYPE=1; ROWNUM=0; VALUE=' ';
        %if &layout=AXIS %then %do;
            COLID=pos; TXTVar=catx(' / ',measure,_TRTLBL,catx(' ','Panel',band)); VALUE=period;
        %end;
        %else %if &layout=CHANGE %then %do;
            COLID=series; TXTVar=catx(' / ',measure,period,_TRTLBL);
        %end;
        %else %do;
            COLID=armid; TXTVar=measure;
            if period ne 'Overall' then TXTVar=catx(' / ',measure,period);
        %end;
        output;
        RTYPE=2; STATTYPE='CONT';
        ROWNUM=1; TXTVar='  n / Missing'; VALUE=catx(' / ',n,nm); output;
        ROWNUM=2; TXTVar='  Median'; VALUE='NE'; if n then VALUE=strip(put(med,best12.)); output;
        ROWNUM=3; TXTVar='  Q1, Q3'; VALUE='NE'; if n then VALUE=catx(', ',put(q1,best9.),put(q3,best9.)); output;
        ROWNUM=4; TXTVar='  Mean'; VALUE='NE'; if n then VALUE=strip(put(av,best10.)); output;
        ROWNUM=5; TXTVar='  SD'; VALUE='NE'; if n>1 then VALUE=strip(put(sd,best10.)); output;
        ROWNUM=6; TXTVar='  Min, Max'; VALUE='NE'; if n then VALUE=catx(', ',put(lo,best9.),put(hi,best9.)); output;
        keep SOCN ROWNUM RTYPE COLID TXTVar STATTYPE VALUE;
    run;
    %measure_numeric_grid_checks;
    %let RowLabel=Parameter / Statistic;
    %let SpanLabel=Actual Treatment;
    %let Bodyftnote3=n / Missing counts numeric and missing values on records present. SD is sample SD. NE = Not estimable.;
    %if &layout=ARM %then %do; %Finish_Table; %end;
    %else %do; %measure_time_headers; %end;
%mend;

%macro measure_time_headers;
    %local _NCOL _COLS TRTHDR1 TRTHDR2 TRTHDR3 TRTHDR4;
    %if &layout=CHANGE %then %do;
        %let _NCOL=2; %let _COLS=COL1 COL2;
        %let RowLabel=Parameter / Visit / Actual Treatment;
        %let SpanLabel=Analysis Values;
        %let TRTHDR1=Observed (AVAL); %let TRTHDR2=Change (CHG);
    %end;
    %else %do;
        %let _NCOL=4; %let _COLS=COL1 COL2 COL3 COL4;
        %let RowLabel=Parameter / Actual Treatment;
        %let SpanLabel=Analysis Visits in Sequence;
        %if &id=T066 %then %let SpanLabel=Postdose Time Points in Sequence;
        %let TRTHDR1=First; %let TRTHDR2=Second; %let TRTHDR3=Third; %let TRTHDR4=Fourth;
        %let Bodyftnote4=Each panel continues the time sequence. Blank columns at the end of a panel have no further time point.;
    %end;
    %Finish_Table;
%mend;
