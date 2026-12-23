/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : events.sas
 Purpose   : Register exposure, medical history, medication and adverse event jobs
**************************************************************************/
/* One registry drives selection, program attribution and execution. */
%macro event_jobs(action);
    %&action(t_exposure,ADEX,T018 T020 T021);
    %&action(t_mh,ADMH,T022 T023 T024 T025);
    %&action(t_cm,ADCM,T026 T027 T028 T029 T030 T031 T032 T033);
    %&action(t_ae_time,ADAE,T036 T037 T038 T039 T040 T041 T042 T043 T044 T045);
    %&action(t_ae_relationship,ADAE,T046 T047 T048 T049 T050 T051);
    %&action(t_ae_severity,ADAE,T052 T053 T054 T055 T056 T057 T058 T059 T060 T061 T062 T063 T067 T068);
    %&action(t_ae_socpt,ADAE,T077 T078 T079 T080 T081 T082 T083 T084 T085 T086 T087 T088 T089 T090 T091 T092 T093);
    %&action(t_ae_overview,ADAE,T095 T096 T097 T098 T099 T100 T101 T102 T103 T104 T105);
    %&action(l_ae_special,ADAE,L001 L002 L003 L004 L005 L006 L007 L008 L009 L012 L013 L014 L015);
    %&action(l_exposure,ADEX,L010 L036 L039 L040 L041 L042);
    %&action(l_mh_cm,ADCM,L029 L030 L031 L032);
    %&action(l_mh_cm,ADMH,L048 L049 L050 L051);
%mend;

%macro register_event(program,domain,jobs);
    %let event_ids=&event_ids &jobs;
%mend;

%macro run_event(program,domain,jobs);
    %local j id src kind entry key;
    %let entry=event_&program;
    %if &domain=ADAE %then %let key=AESEQ;
    %else %if &domain=ADMH %then %let key=MHSEQ;
    %else %if &domain=ADCM %then %let key=CMSEQ;
    %else %let key=ASEQ;
    %let src=_tlf_event_&domain;
    %let kind=TABLE;
    %if %substr(&jobs,1,1)=L %then %let kind=LISTING;
    %do j=1 %to %sysfunc(countw(&jobs));
        %let id=%scan(&jobs,&j);
        %if &Only=ALL or %sysfunc(indexw(&Only,&id))>0 %then %do;
            %let OutputPROGName=&program;
            %put NOTE: [Dummy183] Starting &id from &program..sas;
            %if not %sysfunc(exist(work.&src)) %then %do; %event_input; %end;
            %&entry;
            %guard(&id);
            %if &_ok and &_id=&id %then %do; %event_output_checks; %end;
            %else %do; %fatal(&id did not complete. Inspect the preceding diagnostics.); %end;
        %end;
    %end;
%mend;

%macro event_input;
    %local chars nums bad flag vars i;
    %let _ok=1;
    %check(ds=adam.adsl,chars=SEX AGEGR1 EOSSTT,nums=TRTSDT TRTEDT);
    %if &domain=ADAE %then %do;
        %let chars=AEBODSYS AEDECOD AESEV AEREL AEOUT AESER AESDTH AESHOSP AESLIFE AESDISAB AESCONG AESCAN AESOD
                   TRTEMFL ADURU AESTDTC AEENDTC ASTDTF AENDTF;
        %let nums=ASTDT AENDT ASTDY AENDY ADURN LDOSEDTM;
        %let vars=TRTEMFL AESER AESDTH AESHOSP AESLIFE;
    %end;
    %else %if &domain=ADMH %then %do;
        %let chars=MHBODSYS MHDECOD MHTERM MHPRESP MHOCCUR MHSTDTC MHENDTC AHIST MHENRF MHCAT;
        %let nums=ASTDY AENDT AENDY;
        %let vars=MHPRESP MHOCCUR;
    %end;
    %else %if &domain=ADCM %then %do;
        %let chars=CMTRT CMDECOD CMCLAS CMSTDTC CMENDTC CMROUTE CMDOSU CMDOSFRQ CMINDC
                   PREFL ONTRTFL FUPFL ASTDTF AENDTF;
        %let nums=CMDOSE ASTDT AENDT;
        %let vars=PREFL ONTRTFL FUPFL;
    %end;
    %else %if &domain=ADEX %then %do;
        %let chars=PARAMCD PARAM AVALC EXSTDTC EXENDTC EXROUTE EXADJ EXDOSU;
        %let nums=EXSEQ ASTDT AENDT ASTDY AENDY AVAL PARAMN;
    %end;
    %else %do; %fatal(Unsupported event domain &domain); %end;
    %check(ds=adam.&domain,chars=STUDYID USUBJID &chars,nums=&key &nums);
    %check_link(ds=adam.&domain);
    %if %length(&vars) %then %do;
        %do i=1 %to %sysfunc(countw(&vars,%str( )));
            %let flag=%scan(&vars,&i);
            %flagcheck(ds=adam.&domain,var=&flag);
        %end;
    %end;
    %if not &_ok %then %do; %fatal(%superq(_reason)); %end;
    proc sql;
        create table _tlf_input as
        select a.*,p._TRTID,p._TRTLBL,p.SEX as _sex,p.AGEGR1 as _ageg,p.EOSSTT as _status,
               p.TRTSDT as _firstdose,p.TRTEDT as _lastdose
        from adam.&domain(keep=STUDYID USUBJID &chars &key &nums) as a
        inner join _tlf_pop as p on a.STUDYID=p.STUDYID and a.USUBJID=p.USUBJID
        order by a.USUBJID,a.&key;
    quit;
    data &src;
        set _tlf_input;
        %if &domain=ADAE %then %do;
            length _unit $20;
            _unit=upcase(strip(ADURU));
            select (AESEV);
                when ('MILD') _sev=1;
                when ('MODERATE') _sev=2;
                when ('SEVERE') _sev=3;
                otherwise _sev=.;
            end;
        %end;
    run;
    proc sql noprint;
        select count(*) into :bad trimmed from
          (select USUBJID,&key,count(*) as nr from &src
           group by USUBJID,&key having missing(&key) or calculated nr>1);
    quit;
    %guard(Preparing &domain safety input);
    %if &bad %then %do; %fatal(&domain has missing or duplicate &key within a subject.); %end;
    %event_profile_checks;
%mend;

%macro event_begin(stem,title,filter=1);
    %begin(id=&id,kind=&kind,stem=&id.-&stem,title=&title,source=ADSL and &domain);
    data _tlf_sel;
        set &src;
        if &filter;
    run;
    %guard(Selecting &id);
    %event_selection_check;
%mend;

%macro event_list(fields=,heads=,widths=,sort=,note=);
    %local i n width total field;
    %let fields=_TRTLBL USUBJID &fields;
    %let heads=Actual Treatment|Subject ID|&heads;
    %let n=%sysfunc(countw(&fields,%str( )));
    %if %sysfunc(countw(%superq(heads),%str(|))) ne &n or %sysfunc(countw(&widths)) ne &n %then %do;
        %fatal(&id listing definition has inconsistent lengths.);
    %end;
    %Listing_Layout(n=&n);
    %let total=0;
    %do i=1 %to &n;
        %let width=%scan(&widths,&i);
        %let total=%eval(&total+&width);
        %LCol(i=&i,head=%qscan(%superq(heads),&i,%str(|)),width=&width);
    %end;
    %if &total ne 100 %then %do; %fatal(&id listing widths do not total 100.); %end;
    proc sort data=_tlf_listin out=qc.&id.source;
        by _TRTID USUBJID &sort;
    run;
    data _tlf_list;
        length C1-C&n $256;
        set qc.&id.source;
        ROWNUM=_n_; TRTORD=_TRTID;
        %do i=1 %to &n;
            %let field=%scan(&fields,&i,%str( ));
            if missing(&field) then C&i='[Missing]';
            else C&i=strip(vvalue(&field));
        %end;
        keep USUBJID TRTORD ROWNUM &_LCOLS;
    run;
    %guard(Formatting &id listing);
    %let Bodyftnote1=&note;
    %let Bodyftnote4=[Missing] denotes a missing value. Repeated treatment and subject labels can be suppressed within a page.;
    %Finish_Listing;
%mend;
