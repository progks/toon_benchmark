/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : setup.sas
 Purpose   : Validate inputs, prepare the safety population and record run status
**************************************************************************/
%macro fatal(msg);
    %put ERROR: &msg;
    %abort cancel;
%mend;

%macro guard(stage);
    %if &syscc>4 or &syserr>4 %then %do;
        %fatal(&stage failed. Check the SAS log. SYSCC=&syscc SYSERR=&syserr);
    %end;
%mend;

%macro check(ds=,chars=,nums=);
    %local did i v vn rc vars typ;
    %if not &_ok %then %return;
    %let did=%sysfunc(open(&ds,i));
    %if &did=0 %then %do;
        %let _ok=0;
        %let _reason=Cannot open &ds;
        %return;
    %end;
    %do typ=1 %to 2;
        %if &typ=1 %then %let vars=&chars;
        %else %let vars=&nums;
        %if %length(%superq(vars)) %then %do;
        %do i=1 %to %sysfunc(countw(&vars));
            %let v=%scan(&vars,&i);
            %let vn=%sysfunc(varnum(&did,&v));
            %if &vn=0 %then %do;
                %let _ok=0;
                %let _reason=Missing required variable &ds..&v;
            %end;
            %else %if (&typ=1 and %sysfunc(vartype(&did,&vn)) ne C) or
                      (&typ=2 and %sysfunc(vartype(&did,&vn)) ne N) %then %do;
                %let _ok=0;
                %let _reason=Unexpected type for &ds..&v;
            %end;
        %end;
        %end;
    %end;
    %let rc=%sysfunc(close(&did));
%mend;

%macro nobs(ds,mvar);
    %local did rc;
    %let did=%sysfunc(open(&ds,i));
    %if &did %then %do;
        %let &mvar=%sysfunc(attrn(&did,nlobs));
        %let rc=%sysfunc(close(&did));
    %end;
    %else %do;
        %let &mvar=0;
        %let _ok=0;
        %let _reason=Cannot open expected intermediate dataset &ds;
    %end;
%mend;

%macro mark(status);
    data _tlf_status1;
        if 0 then set qc.RunStatus;
        ID=symget('_id'); KIND=symget('_kind'); STEM=symget('_stem');
        STATUS="&status"; DETAIL=symget('_reason');
        CREATED=datetime();
        output;
        stop;
    run;
    proc append base=qc.RunStatus data=_tlf_status1; run;
    %put NOTE: TLF &_id &status - %superq(_reason);
%mend;

%macro begin(id=,kind=TABLE,stem=,title=,source=,actual=Y);
    %local j cleanup item;
    %let _id=&id;
    %let _kind=&kind;
    %let _stem=&stem;
    %let OutputDSName=&stem;
    %let SourceText=&source;
    %if &actual=Y %then %let SourceText=&source%str(; actual treatment from ADSL.TRT01A);
    %let _ok=1;
    %let _reason=;
    %let _empty=0;
    %let Bodytitle1=&title;
    %let Bodytitle2=Safety Set;
    %do j=1 %to 15;
        %global Bodyftnote&j;
        %let Bodyftnote&j=;
    %end;
    /* Never recycle a prior job's printable data after an input failure. */
    %let cleanup=_tlf_aeall _tlf_aelist _tlf_anyrow _tlf_bdsall _tlf_bdsnumeric _tlf_bdssel
                  _tlf_catmap _tlf_cats _tlf_catsrc _tlf_cells _tlf_eventkeys _tlf_expand _tlf_grid
                  _tlf_lcost _tlf_list _tlf_lpagein _tlf_members _tlf_n _tlf_numall _tlf_numdups
                  _tlf_numericparams _tlf_numgrid _tlf_numgroups _tlf_numstat _tlf_pagecost _tlf_pagein
                  _tlf_piece _tlf_pt _tlf_pt0 _tlf_ptrows _tlf_sev _tlf_sevpop _tlf_shell _tlf_soc
                  _tlf_soc0 _tlf_socrows _tlf_status1 _tlf_strata _tlf_strata0 _tlf_teae _tlf_unique
                  _tlf_values _tlf_vslist _tlf_vslist0 _tlf_wide _tlf_wide_alg _tlf_worst _tlf_final;
    proc datasets library=work nolist;
        %do j=1 %to %sysfunc(countw(&cleanup));
            %let item=%scan(&cleanup,&j);
            %if %sysfunc(exist(work.&item)) %then %do;
                delete &item;
            %end;
        %end;
    quit;
    data _tlf_cells;
        length SOCN ROWNUM RTYPE COLID 8 TXTVar $1000 STATTYPE $12 VALUE $60;
        call missing(SOCN,ROWNUM,RTYPE,COLID,TXTVar,STATTYPE,VALUE);
        stop;
    run;
%mend;

%macro check_link(ds=);
    %local bad;
    %if not &_ok %then %return;
    proc sql noprint;
        select count(*) into :bad trimmed from &ds as a
        where not exists
          (select * from adam.adsl as p
           where a.STUDYID=p.STUDYID and a.USUBJID=p.USUBJID);
    quit;
    %if &bad>0 %then %do;
        %let _ok=0;
        %let _reason=&ds has &bad records with subject keys absent from ADSL;
    %end;
%mend;

%macro join_pop(ds=,out=);
    proc sql;
        create table &out as
        select a.*,p._TRTID,p._TRTLBL
        from &ds as a inner join _tlf_pop as p
          on a.STUDYID=p.STUDYID and a.USUBJID=p.USUBJID;
    quit;
%mend;

%macro flagcheck(ds=,var=);
    %local bad;
    %if not &_ok %then %return;
    proc sql noprint;
        select count(*) into :bad trimmed from &ds
        where not missing(&var) and upcase(strip(&var)) not in ('Y','N');
    quit;
    %if &bad>0 %then %do;
        %let _ok=0;
        %let _reason=Unexpected nonblank Y/N flag values in &ds..&var;
    %end;
%mend;

%macro verify_inputs;
    %local manifest domains i domain required_c required_n expected_rows expected_subjects
           actual_rows actual_subjects invalid num_domains;
    %let manifest=&CodeDir.&D183Sep.metadata&D183Sep.required_datasets.csv;
    %if not %sysfunc(fileexist(&manifest)) %then %do; %fatal(Missing &manifest); %end;
    data _tlf_requirements;
        length dataset $32 study $32 chars nums $1024;
        infile "&manifest" firstobs=2 dsd dlm=',' truncover lrecl=4096;
        input dataset :$32. study :$32. nrows subjects nvars chars :$1024. nums :$1024.;
        nums=compress(nums,'0D'x);
        if _error_ or cmiss(of dataset study nrows subjects nvars chars nums)
           or study ne 'CDISCPILOT01' or not prxmatch('/^[A-Z0-9_ ]+$/',cats(chars,' ',nums)) then do;
            putlog 'ERROR: [Dummy183] Invalid input profile row: ' _n_= dataset=;
            abort cancel;
        end;
    run;
    %guard(Reading input profile);
    %let domains=ADSL ADAB ADAE ADCM ADEG ADEX ADLB ADMH ADPC ADPP ADVS;
    proc sql noprint;
        select count(*) into :num_domains trimmed from _tlf_requirements;
    quit;
    %guard(Checking input profile size);
    %if &num_domains ne %sysfunc(countw(&domains)) %then %do;
        %fatal(Unexpected number of datasets in &manifest);
    %end;
    %do i=1 %to %sysfunc(countw(&domains));
        %let domain=%scan(&domains,&i);
        proc sql noprint;
            select chars,nums,nrows,subjects
            into :required_c trimmed,:required_n trimmed,:expected_rows trimmed,:expected_subjects trimmed
            from _tlf_requirements where dataset="&domain";
        quit;
        %guard(Reading &domain input requirements);
        %if &sqlobs ne 1 %then %do; %fatal(Need one &domain row in &manifest); %end;
        %check(ds=adam.&domain,chars=&required_c,nums=&required_n);
        %if not &_ok %then %do; %fatal(%superq(_reason)); %end;
        proc sql noprint;
            select count(*),count(distinct USUBJID),sum(STUDYID ne 'CDISCPILOT01' or missing(USUBJID))
            into :actual_rows trimmed,:actual_subjects trimmed,:invalid trimmed from adam.&domain;
        quit;
        %guard(Checking &domain against the input profile);
        %if &actual_rows ne &expected_rows or &actual_subjects ne &expected_subjects or &invalid ne 0 %then %do;
            %fatal(&domain profile mismatch: rows &actual_rows/&expected_rows subjects &actual_subjects/&expected_subjects invalid keys &invalid);
        %end;
    %end;
    %put NOTE: [Dummy183] Input profile verified for &num_domains datasets.;
%mend;

%macro initialize;
    %local bad dup studies nr i;
    %if %sysfunc(libref(adam))=0 or %sysfunc(libref(qc))=0 %then %do;
        %if %sysfunc(libref(adam))=0 %then %put NOTE: [Dummy183] ADAM is already assigned.;
        %if %sysfunc(libref(qc))=0 %then %put NOTE: [Dummy183] QC is already assigned.;
        %fatal(Reset the SAS session before submitting the suite. A new editor tab is not a new session.);
    %end;
    proc sql noprint;
        select count(*) into :bad trimmed from dictionary.tables
        where libname='WORK' and substr(memname,1,5)='_TLF_';
    quit;
    %if &bad>0 %then %do; %fatal(Use a fresh session. WORK already contains _TLF_ members.); %end;
    libname adam "&AdamDir." access=readonly;
    %if %sysfunc(libref(adam)) ne 0 %then %do;
        %fatal(Cannot assign input ADAM library.);
    %end;
    %let _ok=1;
    %if &Only=ALL %then %do; %verify_inputs; %end;
    %check(ds=adam.adsl,chars=STUDYID USUBJID SAFFL TRT01A);
    %if not &_ok %then %do; %fatal(%superq(_reason)); %end;
    proc sql noprint;
        select count(*) into :bad trimmed from adam.adsl
        where STUDYID ne 'CDISCPILOT01' or missing(USUBJID);
        select count(*) into :dup trimmed from
          (select STUDYID,USUBJID,count(*) as NR from adam.adsl
           group by STUDYID,USUBJID having calculated NR>1);
        select count(distinct STUDYID) into :studies trimmed from adam.adsl;
    quit;
    %if &bad>0 or &dup>0 or &studies ne 1 %then %do;
        %fatal(ADSL must contain only CDISCPILOT01 and unique nonmissing subject keys.);
    %end;
    %flagcheck(ds=adam.adsl,var=SAFFL);
    %if not &_ok %then %do; %fatal(%superq(_reason)); %end;
    proc sql noprint;
        select count(*) into :bad trimmed from adam.adsl
        where missing(SAFFL) or (upcase(strip(SAFFL))='Y' and missing(TRT01A));
    quit;
    %if &bad>0 %then %do; %fatal(Missing safety flag or missing actual treatment in safety population.); %end;

    data _tlf_pop0;
        length _TRTLBL $1000;
        set adam.adsl;
        where upcase(strip(SAFFL))='Y';
        _TRTLBL=strip(TRT01A);
    run;
    proc sql noprint;
        select count(*) into :_NP trimmed from _tlf_pop0;
        select distinct STUDYID into :ProtNum trimmed from _tlf_pop0;
        create table _tlf_trt0 as
          select _TRTLBL,count(*) as DENOM from _tlf_pop0
          group by _TRTLBL order by _TRTLBL;
        select count(*) into :_NTRT trimmed from _tlf_trt0;
    quit;
    %if &_NP=0 or &_NTRT<1 or &_NTRT>4 %then %do;
        %fatal(Expected nonempty safety population with 1-4 actual treatment groups.);
    %end;
    %let _NCOL=%eval(&_NTRT+1);
    %let _COLS=;
    %do i=1 %to &_NCOL;
        %let _COLS=&_COLS COL&i;
        %global TRTHDR&i;
    %end;
    data _tlf_den;
        length _TRTLBL $1000;
        set _tlf_trt0 end=last;
        COLID=_n_; output;
        if last then do;
            COLID=&_NCOL.; _TRTLBL='Total'; DENOM=&_NP.; output;
        end;
    run;
    proc sql;
        create table _tlf_pop as
        select a.*,t.COLID as _TRTID
        from _tlf_pop0 as a inner join _tlf_den as t
          on a._TRTLBL=t._TRTLBL and t.COLID<=&_NTRT.;
    quit;
    data _null_;
        set _tlf_den;
        length h $1500;
        h=trim(tranwrd(_TRTLBL,'"','""'))||'#(N='||strip(put(DENOM,best12.))||')';
        call symputx(cats('TRTHDR',COLID),h,'G');
        call symputx(cats('TRTSPAN',COLID),translate(h,' ','#'),'G');
    run;
    /* Do not overwrite an earlier suite run, even in the same second. */
    %if %sysfunc(fileexist(&RunDir.)) %then %do;
        %fatal(Output run directory already exists. Run again after one second.);
    %end;
    options dlcreatedir;
    libname _tlfmk "&RunDir.";
    %if %sysfunc(libref(_tlfmk)) ne 0 %then %do; %fatal(Cannot create run output directory.); %end;
    libname _tlfmk clear;
    libname _tlfmk "&RunDir.&D183Sep.tables";
    %if %sysfunc(libref(_tlfmk)) ne 0 %then %do; %fatal(Cannot create tables directory.); %end;
    libname _tlfmk clear;
    libname _tlfmk "&RunDir.&D183Sep.listings";
    %if %sysfunc(libref(_tlfmk)) ne 0 %then %do; %fatal(Cannot create listings directory.); %end;
    libname _tlfmk clear;
    libname qc "&RunDir.&D183Sep.qc";
    options nodlcreatedir;
    %if %sysfunc(libref(qc)) ne 0 %then %do;
        %fatal(Cannot create output directories. OutputDir must already exist and be writable.);
    %end;
    data qc.Denominators; set _tlf_den; run;
    data qc.RunStatus;
        length ID $4 KIND $8 STEM $80 STATUS $20 DETAIL $1000 CREATED 8;
        format CREATED datetime20.;
        call missing(of _all_);
        stop;
    run;
    %output_style;
%mend;

%macro ae_input;
    %local bad;
    %check(ds=adam.adae,chars=STUDYID USUBJID TRTEMFL AEBODSYS AEDECOD AESEV AESER AEOUT,nums=AESEQ);
    %check_link(ds=adam.adae);
    %flagcheck(ds=adam.adae,var=TRTEMFL);
    %flagcheck(ds=adam.adae,var=AESER);
    %if not &_ok %then %return;
    proc sql noprint;
        select count(*) into :bad trimmed from
          (select STUDYID,USUBJID,AESEQ,count(*) as nr from adam.adae
           group by STUDYID,USUBJID,AESEQ having missing(AESEQ) or calculated nr>1);
    quit;
    %if &bad>0 %then %do;
        %let _ok=0;
        %let _reason=Missing or repeated AESEQ within a subject;
        %return;
    %end;
    %join_pop(ds=adam.adae,out=_tlf_aeall);
    data _tlf_teae;
        length SOC PT $1000;
        set _tlf_aeall;
        if upcase(strip(TRTEMFL))='Y';
        SOC=coalescec(strip(AEBODSYS),'[Uncoded SOC]');
        PT=coalescec(strip(AEDECOD),'[Uncoded PT]');
    run;
    %guard(Preparing ADAE);
%mend;
