/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : t_disposition.sas
 Purpose   : Summarize disposition, treatment assignments and study milestones
 Input     : ADSL
 Output    : RTF and QC datasets
**************************************************************************/
%macro T006;
    %adsl_table(id=T006,stem=Screen-Failures-by-Site,title=Screen Failures by Region and Site,
        population=All ADSL Subjects,chars=ARM REGION1 SITEID,build=screen_sites);
%mend;

%macro screen_sites;
    proc sql;
        create table _tlf_regions as
        select REGION1,0 as detail,' ' as SITEID length=40,count(*) as DENOM,
               sum(ARM='Screen Failure') as N from &pop group by REGION1
        union all
        select REGION1,1,SITEID,count(*),sum(ARM='Screen Failure')
        from &pop group by REGION1,SITEID
        order by REGION1,detail,SITEID;
    quit;
    data qc.T006counts;
        length TXTVar $1000;
        set _tlf_regions;
        by REGION1;
        COLID=1;
        if first.REGION1 then do;
            SOCN+1; ROWNUM=0; RTYPE=1;
            TXTVar=catx(' ','Region',coalescec(REGION1,'[Missing]'));
        end;
        else do;
            ROWNUM+1; RTYPE=2;
            TXTVar="&_LineIndent1.Site "||strip(coalescec(SITEID,'[Missing]'));
        end;
    run;
    %let RowLabel=Region / Site;
    %let Bodyftnote2=Screen failures (ARM = Screen Failure) divided by all ADSL subjects within that region or site.;
    %let Bodyftnote3=Region totals include their sites. Do not add the two levels.;
    %adsl_ratios;
%mend;

%macro T007;
    %adsl_table(id=T007,stem=Screening-Pathway,title=Screening and Treatment Milestones,
        population=All ADSL Subjects,chars=ARM,nums=RANDDT TRTSDT,build=adsl_indicators);
%mend;

%macro T008;
    %adsl_table(id=T008,stem=Assignment-Matrix,title=Planned versus Actual Treatment,
        population=Randomized Subjects,filter=not missing(RANDDT),arm=TRT01A,
        chars=TRT01P,nums=RANDDT,build=assignment_matrix);
%mend;

%macro assignment_matrix;
    %let RowLabel=Planned Treatment;
    %let SpanLabel=Actual Treatment - n (%);
    %let Bodyftnote2=Rows use TRT01P. Percentages use column N among subjects with a recorded RANDDT.;
    %let Bodyftnote3=Missing assignments are a separate category when present.;
    %Cat_Component(var=TRT01P,group=1,label=Planned assignment,suffix=counts,pop=&pop,den=&den);
%mend;

%macro T009;
    %adsl_table(id=T009,stem=Randomization-by-Site,title=Randomized Subjects by Site,
        population=Randomized Subjects,filter=not missing(RANDDT),arm=TRT01P,
        chars=SITEID,nums=RANDDT,build=site_distribution);
%mend;

%macro T010;
    %adsl_table(id=T010,stem=Treatment-by-Site,title=Treated Subjects by Site,
        population=Treated Subjects,filter=not missing(TRTSDT),arm=TRT01A,
        chars=SITEID,nums=TRTSDT,build=site_distribution);
%mend;

%macro site_distribution;
    %let RowLabel=Study Site;
    %if &_id=T009 %then %let Bodyftnote2=Randomization requires a recorded RANDDT.;
    %else %let Bodyftnote2=Treatment initiation requires a recorded TRTSDT.;
    %let Bodyftnote3=Percentages use the column total across sites.;
    %Cat_Component(var=SITEID,group=1,label=Site identifier,suffix=counts,pop=&pop,den=&den);
%mend;

%macro T011;
    %adsl_table(id=T011,stem=Population-Membership,title=Analysis Populations by Planned Assignment,
        population=All ADSL Subjects,arm=TRT01P,chars=SAFFL,nums=RANDDT TRTSDT,build=adsl_indicators);
%mend;

%macro T012;
    %adsl_table(id=T012,stem=Follow-Up-Coverage,title=Availability of Follow-up Information,
        population=Safety Set,filter=SAFFL='Y',arm=TRT01A,chars=SAFFL,
        nums=EOSDT TRTEDT TRTDURD LSTALVDT,build=adsl_indicators);
%mend;

%macro T013;
    %adsl_table(id=T013,stem=Non-Safety-Assignment,title=Assignment and Randomization Outside the Safety Set,
        population=All ADSL Subjects,chars=SAFFL ARM,nums=RANDDT,build=non_safety);
%mend;

%macro non_safety;
    proc sql;
        create table _tlf_non_safety as
        select count(*) as DENOM,sum(SAFFL='N') as N,
               sum(SAFFL='N' and not missing(RANDDT)) as randomized from &pop;
        create table _tlf_arm_counts as
        select ARM,count(*) as arm_n from &pop where SAFFL='N' group by ARM order by ARM;
    quit;
    data qc.T013counts;
        length TXTVar $1000;
        set _tlf_non_safety;
        COLID=1; SOCN=1; ROWNUM=0; RTYPE=1;
        TXTVar='Not in safety set'; output;
        DENOM=N; RTYPE=2;
        ROWNUM=1; TXTVar='  Randomization date recorded'; N=randomized; output;
        ROWNUM=2; TXTVar='  Randomization date missing'; N=DENOM-randomized; output;
        if DENOM>0 then do until(done);
            set _tlf_arm_counts end=done;
            ROWNUM+1; TXTVar='  Arm: '||strip(coalescec(ARM,'[Missing]')); N=arm_n; output;
        end;
        stop;
        keep SOCN ROWNUM RTYPE COLID TXTVar N DENOM ARM;
    run;
    %let RowLabel=Safety Set Membership;
    %let Bodyftnote2=The first row uses all ADSL subjects. Indented rows use only subjects with SAFFL = N.;
    %let Bodyftnote3=ARM and RANDDT describe separate classifications. No reason for exclusion is inferred.;
    %adsl_ratios;
%mend;

%macro T014;
    %adsl_table(id=T014,stem=Missing-Treatment-Data,title=Missing Treatment Data by Study Status,
        population=Safety Set,filter=SAFFL='Y',arm=TRT01A,chars=SAFFL EOSSTT,
        nums=TRTEDT TRTDURD,build=stratified_status);
%mend;

%macro T015;
    %adsl_table(id=T015,stem=Safety-Disposition,title=Study Disposition by Actual Treatment,
        population=Safety Set,filter=SAFFL='Y',arm=TRT01A,chars=SAFFL EOSSTT,build=adsl_indicators);
%mend;

%macro T016;
    %adsl_table(id=T016,stem=Randomized-Disposition,title=Study Disposition by Age Group and Planned Treatment,
        population=Randomized Subjects,filter=not missing(RANDDT),arm=TRT01P,
        chars=AGEGR1 EOSSTT,nums=RANDDT,build=stratified_status);
%mend;

%macro T017;
    %adsl_table(id=T017,stem=Treatment-Concordance,title=Concordance of Planned and Actual Treatment,
        population=Safety Set,filter=SAFFL='Y',arm=TRT01A,chars=SAFFL TRT01P,build=adsl_indicators);
%mend;

%macro indicator_rows;
    %let Bodyftnote2=Percentages use column N.;
    %if &_id=T007 %then %do;
        %let RowLabel=Milestone;
        %adsl_row(1,Screen failure,condition=ARM='Screen Failure')
        %adsl_row(2,Randomization date recorded,condition=not missing(RANDDT))
        %adsl_row(3,First dose date recorded,condition=not missing(TRTSDT))
        %adsl_row(4,Randomized without first dose date,condition=not missing(RANDDT) and missing(TRTSDT))
        %adsl_row(5,First dose without randomization date,condition=missing(RANDDT) and not missing(TRTSDT))
        %let Bodyftnote3=Based on ARM and recorded RANDDT and TRTSDT. Rows can overlap and do not establish eligibility.;
    %end;
    %else %if &_id=T011 %then %do;
        %let RowLabel=Population;
        %adsl_row(1,Randomized,condition=not missing(RANDDT))
        %adsl_row(2,Treated,condition=not missing(TRTSDT))
        %adsl_row(3,Safety set,condition=SAFFL='Y')
        %let Bodyftnote3=Based on recorded RANDDT and TRTSDT and SAFFL = Y respectively. Memberships can overlap.;
        %let Bodyftnote4=Screen Failure is a status in TRT01P and not a dose group.;
    %end;
    %else %if &_id=T012 %then %do;
        %let RowLabel=Information Recorded;
        %adsl_row(1,End of study date,condition=not missing(EOSDT))
        %adsl_row(2,Last dose date,condition=not missing(TRTEDT))
        %adsl_row(3,Treatment duration,condition=not missing(TRTDURD))
        %adsl_row(4,Date last known alive,condition=not missing(LSTALVDT))
        %let Bodyftnote3=Rows count nonmissing EOSDT / TRTEDT / TRTDURD / LSTALVDT respectively. No values are imputed.;
    %end;
    %else %if &_id=T015 %then %do;
        %let RowLabel=End of Study Status;
        %adsl_row(1,Completed,condition=EOSSTT='COMPLETED')
        %adsl_row(2,Discontinued,condition=EOSSTT='DISCONTINUED')
        %adsl_row(3,Missing,condition=missing(EOSSTT))
        %adsl_row(4,Other,condition=not missing(EOSSTT) and EOSSTT not in ('COMPLETED','DISCONTINUED'))
        %let Bodyftnote3=EOSSTT describes study status and does not necessarily describe treatment completion.;
    %end;
    %else %if &_id=T017 %then %do;
        %let RowLabel=Assignment Comparison;
        %adsl_row(1,Same assignment,condition=cmiss(TRT01P,TRT01A)=0 and TRT01P=TRT01A)
        %adsl_row(2,Different assignment,condition=cmiss(TRT01P,TRT01A)=0 and TRT01P ne TRT01A)
        %adsl_row(3,Missing assignment,condition=cmiss(TRT01P,TRT01A)>0)
        %let Bodyftnote3=Compare TRT01P with TRT01A only when both are present. A difference is not classified as a deviation.;
    %end;
    %else %do; %fatal(No indicator rows defined for &_id); %end;
%mend;

%macro stratified_status;
    data _tlf_strata;
        length stratum $80;
        set &pop;
        %if &_id=T014 %then %do;
            stratum=coalescec(EOSSTT,'[Missing]');
        %end;
        %else %do;
            stratum=coalescec(AGEGR1,'[Missing]');
        %end;
        COLID=_TRTID; output;
        COLID=&_NCOL; output;
    run;
    proc sql;
        create table _tlf_stratum_counts as
        select s.stratum,d.COLID,count(p.USUBJID) as DENOM,
        %if &_id=T014 %then %do;
            sum(not missing(p.USUBJID) and missing(p.TRTEDT)) as no_end,
            sum(not missing(p.USUBJID) and missing(p.TRTDURD)) as no_duration
        %end;
        %else %do;
            sum(p.EOSSTT='COMPLETED') as complete,
            sum(p.EOSSTT='DISCONTINUED') as discontinued,
            sum(not missing(p.USUBJID) and missing(p.EOSSTT)) as unknown
        %end;
        from (select distinct stratum from _tlf_strata) as s cross join &den as d
        left join _tlf_strata as p on p.stratum=s.stratum and p.COLID=d.COLID
        group by s.stratum,d.COLID order by s.stratum,d.COLID;
    quit;
    data qc.&_id.counts;
        length TXTVar $1000;
        set _tlf_stratum_counts;
        by stratum;
        if first.stratum then SOCN+1;
        ROWNUM=0; RTYPE=1; N=DENOM; TXTVar=stratum; output;
        RTYPE=2;
        %if &_id=T014 %then %do;
            ROWNUM=1; TXTVar='  Last dose date missing'; N=no_end; output;
            ROWNUM=2; TXTVar='  Treatment duration missing'; N=no_duration; output;
        %end;
        %else %do;
            ROWNUM=1; TXTVar='  Completed'; N=complete; output;
            ROWNUM=2; TXTVar='  Discontinued'; N=discontinued; output;
            ROWNUM=3; TXTVar='  Missing status'; N=unknown; output;
            ROWNUM=4; TXTVar='  Other status'; N=DENOM-complete-discontinued-unknown; output;
        %end;
        keep SOCN ROWNUM RTYPE TXTVar COLID stratum N DENOM;
    run;
    %if &_id=T014 %then %do;
        %let RowLabel=Study Status / Missing Information;
        %let Bodyftnote2=Denominators are within EOSSTT and column. Missing TRTEDT and TRTDURD can overlap.;
    %end;
    %else %do;
        %let RowLabel=Age Group (years) / Study Status;
        %let Bodyftnote2=Subjects with RANDDT recorded. Denominators are within AGEGR1 and column. Status uses EOSSTT.;
    %end;
    %let Bodyftnote3=NE = Not estimable for a zero denominator.;
    %adsl_ratios;
%mend;

%macro T019;
    %adsl_table(id=T019,stem=Study-Information,title=Study Information and Recorded Date Ranges,
        population=All ADSL Subjects,chars=SITEID,nums=RANDDT TRTSDT EOSDT,build=study_information);
%mend;

%macro study_information;
    proc sql;
        create table qc.T019summary as
        select count(*) as subjects,count(distinct SITEID) as sites,
               count(RANDDT) as nr,min(RANDDT) as r1,max(RANDDT) as r2,
               count(TRTSDT) as nt,min(TRTSDT) as t1,max(TRTSDT) as t2,
               count(EOSDT) as neos,min(EOSDT) as e1,max(EOSDT) as e2
        from &pop;
    quit;
    data _tlf_cells;
        length TXTVar $1000 VALUE $60 STATTYPE $12;
        set qc.T019summary;
        SOCN=1; COLID=1; RTYPE=0; STATTYPE='TEXT';
        ROWNUM=1; TXTVar='Subjects'; VALUE=strip(put(subjects,best12.)); output;
        ROWNUM=2; TXTVar='Distinct sites'; VALUE=strip(put(sites,best12.)); output;
        array nums[3] nr nt neos;
        array firstdt[3] r1 t1 e1;
        array lastdt[3] r2 t2 e2;
        do j=1 to 3;
            ROWNUM=j+2;
            TXTVar=scan('Randomization|First dose|End of study',j,'|');
            if nums[j]=0 then VALUE='0 (no recorded dates)';
            else VALUE=catx(' ',put(nums[j],best12.),':',put(firstdt[j],yymmdd10.),'to',put(lastdt[j],yymmdd10.));
            output;
        end;
        keep SOCN ROWNUM RTYPE TXTVar COLID STATTYPE VALUE;
    run;
    %let RowLabel=Study Measure;
    %let SpanLabel=Summary;
    %let Bodyftnote2=Dates show the number of subjects with a recorded date followed by the earliest and latest date.;
    %let Bodyftnote3=Site count uses distinct nonmissing SITEID. Dates use RANDDT / TRTSDT / EOSDT respectively.;
%mend;
