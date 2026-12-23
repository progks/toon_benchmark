/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : t_ae_socpt.sas
 Purpose   : Summarize adverse event incidence by system organ class and preferred term
 Input     : ADSL, ADAE
 Output    : RTF and QC datasets
**************************************************************************/
%macro T076;
    %begin(id=T076,stem=T076-TEAE-SOC-PT,
        title=Treatment-Emergent Adverse Events by SOC and PT,source=ADSL and ADAE);
    %ae_input;
    %if not &_ok %then %do; %mark(BLOCKED); %return; %end;
    data qc.&_id.selection; set _tlf_teae; run;
    proc sql;
        create table _tlf_soc0 as select distinct SOC from _tlf_teae order by SOC;
    quit;
    data _tlf_soc;
        set _tlf_soc0; SOCN=_n_;
    run;
    proc sql;
        create table _tlf_pt0 as
        select distinct s.SOCN,a.SOC,a.PT from _tlf_teae as a
        inner join _tlf_soc as s on a.SOC=s.SOC order by SOCN,PT;
    quit;
    data _tlf_pt;
        set _tlf_pt0; by SOCN;
        if first.SOCN then ROWNUM=0;
        ROWNUM+1;
    run;
    data _tlf_anyrow;
        length TXTVar $1000;
        SOCN=0; ROWNUM=0; RTYPE=0; SHOWSTAT=1;
        TXTVar='Subjects with at least one TEAE';
        output;
    run;
    data _tlf_socrows;
        length TXTVar $1000;
        set _tlf_soc; ROWNUM=0; RTYPE=1; SHOWSTAT=1; TXTVar=SOC;
        keep SOCN ROWNUM RTYPE SHOWSTAT TXTVar;
    run;
    data _tlf_ptrows;
        length TXTVar $1000;
        set _tlf_pt; RTYPE=2; SHOWSTAT=1; TXTVar="&_LineIndent1."||strip(PT);
        keep SOCN ROWNUM RTYPE SHOWSTAT TXTVar;
    run;
    data _tlf_shell; set _tlf_anyrow _tlf_socrows _tlf_ptrows; run;
    proc sql;
        create table _tlf_eventkeys as
        select a.STUDYID,a.USUBJID,a._TRTID as COLID,p.SOCN,p.ROWNUM
        from _tlf_teae as a inner join _tlf_pt as p on a.SOC=p.SOC and a.PT=p.PT;
    quit;
    data _tlf_members;
        set _tlf_eventkeys;
        output;
        ROWNUM=0; output;
        SOCN=0; output;
    run;
    %Incidence;
    %let RowLabel=System Organ Class#  Preferred Term;
    %let SpanLabel=No. of subjects (%);
    %let Bodyftnote1=%str(N = Safety subjects; n = Distinct subjects; percentages use the corresponding column N.);
    %let Bodyftnote2=%str(Selection: TRTEMFL = Y as supplied; no treatment-emergent flag is re-derived.);
    %let Bodyftnote3=%str(Each subject is counted once in Any event, once within each SOC and once within each SOC/PT.);
    %let Bodyftnote4=%str(SOCs and PTs are alphabetical. Missing coding is shown explicitly. Total is independently pooled.);
    %let Bodyftnote5=%str(Continued SOC incidence rows repeat the same results for readability; do not add counts across pages.);
    %Finish_Table;
%mend;

%macro event_t_ae_socpt;
    %local rule label common panel;
    %let rule=1;
    %let common=N;
    %if &id=T077 or &id=T078 %then %do;
        %let common=Y; %let label=Common TEAEs;
        %if &id=T078 %then %do; %let rule=AESEV='SEVERE'; %let label=Common Severe TEAEs; %end;
    %end;
    %else %if &id=T079 %then %do; %let panel=AGEGR1; %let label=TEAEs by Age Group; %end;
    %else %if &id=T080 %then %do; %let rule=AESHOSP='Y'; %let label=TEAEs with Hospitalization Flag; %end;
    %else %if &id=T081 %then %do; %let rule=AESLIFE='Y'; %let label=Life-Threatening TEAEs; %end;
    %else %if &id=T082 %then %do; %let rule=AEREL='POSSIBLE'; %let label=TEAEs with POSSIBLE Relationship; %end;
    %else %if &id=T083 %then %do; %let rule=AEREL='PROBABLE'; %let label=TEAEs with PROBABLE Relationship; %end;
    %else %if &id=T084 %then %do; %let rule=AEREL='REMOTE'; %let label=TEAEs with REMOTE Relationship; %end;
    %else %if &id=T085 %then %do;
        %let rule=AEREL='NONE' or missing(AEREL); %let label=TEAEs with NONE or Missing Relationship;
    %end;
    %else %if &id=T086 or &id=T087 %then %do;
        %let rule=AEREL in ('POSSIBLE','PROBABLE');
        %if &id=T086 %then %do;
            %let rule=&rule and AESER='Y'; %let label=Serious TEAEs with POSSIBLE or PROBABLE Relationship;
        %end;
        %else %do;
            %let rule=&rule and AESEV='SEVERE'; %let label=Severe TEAEs with POSSIBLE or PROBABLE Relationship;
        %end;
    %end;
    %else %if &id=T088 %then %do; %let rule=AEOUT='NOT RECOVERED/NOT RESOLVED'; %let label=Unresolved TEAEs; %end;
    %else %if &id=T089 %then %do; %let rule=AEOUT='RECOVERED/RESOLVED'; %let label=Resolved TEAEs; %end;
    %else %if &id=T090 %then %do; %let rule=AESER='Y'; %let label=Serious TEAEs; %end;
    %else %if &id=T091 %then %do; %let rule=AESEV='SEVERE'; %let label=Severe TEAEs; %end;
    %else %if &id=T092 %then %do;
        %let panel=EOSSTT; %let rule=_status='DISCONTINUED'; %let label=TEAEs in Subjects Who Discontinued;
    %end;
    %else %do;
        %let panel=EOSSTT; %let rule=_status='COMPLETED'; %let label=TEAEs in Subjects Who Completed;
    %end;
    %event_begin(TEAE-Terms,&label by System Organ Class and Preferred Term,filter=TRTEMFL='Y' and (&rule));
    %let RowLabel=System Organ Class#  Preferred Term;
    %let Bodyftnote1=TEAE = TRTEMFL set to Y. Additional selection: &rule..;
    %if &id=T092 or &id=T093 %then %let Bodyftnote1=TEAEs by ADSL.EOSSTT. Study status does not imply a causal relationship with the event.;
    %if &id=T077 or &id=T079 %then %let Bodyftnote1=TEAE = Treatment-emergent adverse event (TRTEMFL set to Y).;
    %coded_tree(parent=AEBODSYS,term=AEDECOD,panel=&panel,common=&common);
%mend;
