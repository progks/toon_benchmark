/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : t_cm.sas
 Purpose   : Summarize medication use by period, class and preferred term
 Input     : ADSL, ADCM
 Output    : RTF and QC datasets
**************************************************************************/
%macro event_t_cm;
    %local parent common panel paired;
    %let parent=CMCLAS;
    %let common=N;
    %let paired=N;
    %if &id=T026 %then %do;
        %event_begin(Prior-Medications,Prior Medications by Class and Drug,filter=PREFL='Y');
    %end;
    %else %if &id=T027 %then %do;
        %event_begin(Prior-Medication-Burden,Prior Medication Subjects and Records by Age Group,filter=PREFL='Y');
        %let panel=AGEGR1; %let paired=Y;
    %end;
    %else %if &id=T028 %then %do;
        %event_begin(On-Treatment-Medications,On-Treatment Medications by Class and Drug,filter=ONTRTFL='Y');
    %end;
    %else %if &id=T029 %then %do;
        %event_begin(Common-Medications,Common On-Treatment Medications by Class and Drug,filter=ONTRTFL='Y');
        %let common=Y;
    %end;
    %else %if &id=T030 %then %do;
        %event_begin(All-Medication-Routes,All Medications by Route and Drug);
        %let parent=CMROUTE;
    %end;
    %else %if &id=T031 %then %do;
        %event_begin(Prior-Medication-Routes,Prior Medications by Route and Drug,filter=PREFL='Y');
        %let parent=CMROUTE;
    %end;
    %else %if &id=T032 %then %do;
        %event_begin(Follow-Up-Medications,Follow-up Medications by Class and Drug,filter=FUPFL='Y');
    %end;
    %else %do;
        %event_begin(On-Treatment-Routes,On-Treatment Medications by Route and Drug,filter=ONTRTFL='Y');
        %let parent=CMROUTE;
    %end;
    %let RowLabel=Medication Class#  Dictionary Term;
    %if &parent=CMROUTE %then %let RowLabel=Route#  Dictionary Term;
    %if &id=T027 %then %let RowLabel=Age Group / Class#  Dictionary Term;
    %let Bodyftnote1=Prior / on-treatment / follow-up use PREFL / ONTRTFL / FUPFL = Y. Drug terms use CMDECOD as supplied.;
    %let Bodyftnote7=UNCODED is a source category and may represent different medications. No drug identity is inferred.;
    %coded_tree(parent=&parent,term=CMDECOD,panel=&panel,paired=&paired,common=&common);
%mend;
