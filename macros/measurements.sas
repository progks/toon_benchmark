/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : measurements.sas
 Purpose   : Register measurement and maximum severity jobs
**************************************************************************/
%macro measurement_jobs(action);
    %&action(t_bds_numeric,ADVS,T004 T034 T035 T064);
    %&action(t_bds_numeric,ADEG,T065);
    %&action(t_bds_numeric,ADPC,T066);
    %&action(t_bds_categories,ADLB,T069 T070 T071);
    %&action(t_ae_grades,ADAE,T072 T073 T074 T075);
    %&action(t_bds_categories,ADAB,T106 T107 T108 T109 T110 T111 T112 T115 T116 T117 T118 T123 T124 T125);
    %&action(t_bds_numeric,ADAB,T113 T114 T119 T126 T127);
    %&action(t_bds_numeric,ADPP,T120 T122);
    %&action(l_measurements,ADVS,L017 L018 L025 L034 L055 L056);
    %&action(l_measurements,ADEG,L019 L020);
    %&action(l_measurements,ADPC,L026);
    %&action(l_measurements,ADAB,L043 L044);
    %&action(l_labs,ADLB,L021 L022 L023 L024 L046 L047);
    %&action(t_bds_numeric,ADPP,T121);
%mend;

%macro register_measurement(program,domain,jobs);
    %let measurement_ids=&measurement_ids &jobs;
%mend;

%macro run_measurement(program,domain,jobs);
    %local j id src key kind entry;
    %let entry=measure_&program;
    %let src=_tlf_measure_&domain;
    %let key=ASEQ;
    %if &domain=ADPP %then %let key=SRCSEQ;
    %if &domain=ADAE %then %let key=AESEQ;
    %let kind=TABLE;
    %if %substr(&jobs,1,1)=L %then %let kind=LISTING;
    %do j=1 %to %sysfunc(countw(&jobs));
        %let id=%scan(&jobs,&j);
        %if &Only=ALL or %sysfunc(indexw(&Only,&id))>0 %then %do;
            %let OutputPROGName=&program;
            %put NOTE: [Dummy183] Starting &id from &program..sas;
            %if not %sysfunc(exist(work.&src)) %then %do; %measure_input; %end;
            %&entry;
            %guard(&id);
            %if &_id ne &id or not &_ok %then %do; %fatal(Unexpected status for &id - %superq(_reason)); %end;
            %if not &pending121 %then %do; %measure_output_checks; %end;
        %end;
    %end;
%mend;

%macro measure_input;
    %local chars nums anchor nr;
    %let _ok=1;
    %check(ds=adam.adsl,chars=SEX AGEGR1);
    %if &domain=ADVS %then %do;
        %let anchor=65032;
        %let chars=PARAM BASETYPE ATPT ABLFL DTYPE VSDTC VISIT;
        %let nums=ATPTN ADT VISITNUM CHG BASE;
    %end;
    %else %if &domain=ADEG %then %do;
        %let anchor=78756;
        %let chars=PARAM ATPT DTYPE EGDTC VISIT AVALC EGORRES EGORRESU;
        %let nums=ATPTN ADT ADTM VISITNUM EGSEQ;
    %end;
    %else %if &domain=ADLB %then %do;
        %let anchor=83652;
        %let chars=LBCAT PARAM AVALC LBORRES LBORRESU LBSTRESU ANRIND BNRIND ANL01FL DTYPE LBDTC ABLFL;
        %let nums=ANRHI ANRLO R2ANRHI ADT;
    %end;
    %else %if &domain=ADAB %then %do;
        %let anchor=6430;
        %let chars=AVALC AVALU PARAM ATPT DTYPE ABLFL ISDTC ISSTRESC ISSPEC;
        %let nums=ISSEQ;
    %end;
    %else %if &domain=ADPC %then %do;
        %let anchor=4479;
        %let chars=ATPT PCSPEC DTYPE AVALU PCORRES PCORRESU ANL02FL PCDTC;
        %let nums=ATPTN ALLOQ PCLLOQ;
    %end;
    %else %if &domain=ADPP %then %do;
        %let anchor=2688;
        %let chars=PPSPEC PARCAT1 PPCAT PPTEST AVALU AVALCAT1 SRCDOM SRCVAR
                   PPTESTCD PPORRESU PPSTRESU PPRFDTC VISIT;
        %let nums=ADT ADY AVALCA1N PPORRES VISITNUM;
    %end;
    %else %if &domain=ADAE %then %do;
        %let anchor=1191;
        %let chars=TRTEMFL AESEV AEREL AEBODSYS AEDECOD;
    %end;
    %else %do; %fatal(Unknown analysis domain &domain); %end;
    %if &domain ne ADAE %then %do;
        %let chars=&chars PARAMCD AVISIT;
        %let nums=&nums AVAL AVISITN;
    %end;
    %check(ds=adam.&domain,chars=STUDYID USUBJID &chars,nums=&key &nums);
    %check_link(ds=adam.&domain);
    %if not &_ok %then %do; %fatal(%superq(_reason)); %end;
    proc sql;
        create table &src as
        select a.*,p._TRTID,p._TRTLBL,p.SEX as _sex,p.AGEGR1 as _ageg
        from adam.&domain(keep=STUDYID USUBJID &key &chars &nums) as a
        inner join _tlf_pop as p on p.STUDYID=a.STUDYID and p.USUBJID=a.USUBJID;
    quit;
    %guard(Preparing &domain safety records);
    %nobs(&src,nr);
    %if &nr ne &anchor %then %do; %fatal(&domain has &nr safety rows rather than &anchor.); %end;
    %if &domain ne ADPP %then %do;
        %measure_unique(ds=&src,by=USUBJID &key,required=&key);
    %end;
%mend;

%macro measure_unique(ds=,by=,required=);
    %local ndup missingkeys;
    proc sort data=&ds(keep=&by) out=_tlf_keys nodupkey dupout=_tlf_badkeys;
        by &by;
    run;
    %guard(Validating &id keys);
    %nobs(_tlf_badkeys,ndup);
    %if &ndup %then %do; %fatal(&id has &ndup duplicate &by keys in &ds. No records collapsed.); %end;
    %if %length(&required) %then %do;
        proc sql noprint;
            select count(*) into :missingkeys trimmed from &ds where missing(&required);
        quit;
        %if &missingkeys %then %do; %fatal(&id has missing &required in &ds.); %end;
    %end;
%mend;

%macro measure_begin(stem,title,params=,filter=1);
    %local nparams seen;
    %begin(id=&id,kind=&kind,stem=&id.-&stem,title=&title,source=ADSL and &domain);
    data _tlf_sel;
        set &src;
        %if %length(&params) %then %do; if findw("&params",strip(PARAMCD),' ')>0; %end;
        if &filter;
    run;
    %guard(Selecting &id);
    %if %length(&params) %then %do;
        %let nparams=%sysfunc(countw(&params));
        proc sql noprint;
            select count(distinct PARAMCD) into :seen trimmed from &src
            where findw("&params",strip(PARAMCD),' ')>0;
        quit;
        %if &seen ne &nparams %then %do; %fatal(&id missing required source parameter among &params.); %end;
    %end;
    %if &id ne T121 %then %do; %measure_reference; %end;
%mend;
