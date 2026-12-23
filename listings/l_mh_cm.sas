/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : l_mh_cm.sas
 Purpose   : List history and medications by source classification or period
 Input     : ADSL, ADCM, ADMH
 Output    : RTF and QC datasets
**************************************************************************/
%macro event_l_mh_cm;
    %if &domain=ADMH %then %do; %history_list; %end;
    %else %do; %medication_list; %end;
%mend;

%macro history_list;
    %if &id=L048 %then %do;
        %event_begin(Medical-History,Medical History Records by System Organ Class and Preferred Term);
    %end;
    %else %if &id=L049 %then %do;
        %event_begin(Prespecified-History,Prespecified Medical History Assessments,filter=MHPRESP='Y');
    %end;
    %else %if &id=L050 %then %do;
        %event_begin(History-End-Date,Medical History Records with Analysis End Date,filter=not missing(AENDT));
    %end;
    %else %do;
        %event_begin(History-Missing-End,Medical History Records Missing Analysis End Date,filter=missing(AENDT));
    %end;
    data _tlf_listin;
        set _tlf_sel;
        format AENDT date9.;
    run;
    %let Bodyftnote2=Listings include assessments as recorded. A question or a negative response is not a confirmed diagnosis.;
    %if &id=L048 %then %do;
        %event_list(fields=MHSEQ MHBODSYS MHDECOD MHTERM MHSTDTC MHENDTC AHIST MHOCCUR,
            heads=Seq|System Organ Class|Preferred Term|Reported Term|Source Start|Source End|History|Occur,
            widths=11 12 4 15 13 12 10 10 8 5,sort=MHBODSYS MHDECOD MHSEQ,
            note=History is AHIST. Occur is the original MHOCCUR response.);
    %end;
    %else %if &id=L049 %then %do;
        %event_list(fields=MHSEQ MHCAT MHTERM MHPRESP MHOCCUR AHIST,
            heads=Seq|Category|Assessment|Prespecified|Occurrence|History,
            widths=14 14 6 18 18 11 10 9,sort=MHTERM MHSEQ,
            note=MHPRESP = Y. MHOCCUR shows the original Y or N response. Blank responses are unknown.);
    %end;
    %else %if &id=L050 %then %do;
        %event_list(fields=MHSEQ MHDECOD MHTERM MHSTDTC MHENDTC AENDT AENDY,
            heads=Seq|Preferred Term|Reported Term|Source Start|Source End|Analysis End|End Day,
            widths=12 13 5 16 14 10 10 12 8,sort=AENDT MHSEQ,
            note=Analysis end date (AENDT) present. End day uses AENDY.);
    %end;
    %else %do;
        %event_list(fields=MHSEQ MHDECOD MHTERM MHSTDTC MHENDTC MHENRF MHOCCUR,
            heads=Seq|Preferred Term|Reported Term|Source Start|Source End|End Reference|Occur,
            widths=12 13 5 15 14 11 11 12 7,sort=MHSTDTC MHSEQ,
            note=AENDT missing. MHENRF is shown as supplied. An absent end date does not establish concurrent history.);
    %end;
%mend;

%macro medication_list;
    %if &id=L029 %then %do;
        %event_begin(Medication-Details,Prior and Concomitant Medication Records);
    %end;
    %else %if &id=L030 %then %do;
        %event_begin(On-Treatment-Details,On-Treatment Medication Classes and Indications,filter=ONTRTFL='Y');
    %end;
    %else %if &id=L031 %then %do;
        %event_begin(Prior-Details,Prior Medications and Administration Routes,filter=PREFL='Y');
    %end;
    %else %do;
        %event_begin(Follow-Up-Details,Follow-up Medication Dates and Indications,filter=FUPFL='Y');
    %end;
    data _tlf_listin;
        length dose $120 phase $12;
        set _tlf_sel;
        format ASTDT AENDT date9.;
        dose=catx(' ',ifc(missing(CMDOSE),'-',strip(put(CMDOSE,best16.))),coalescec(CMDOSU,'-'));
        phase=catx('/',coalescec(PREFL,'-'),coalescec(ONTRTFL,'-'),coalescec(FUPFL,'-'));
    run;
    %if &id=L029 %then %do;
        %event_list(fields=CMSEQ CMTRT CMDECOD CMSTDTC CMENDTC dose CMROUTE phase,
            heads=Seq|Reported Drug|Dictionary Term|Start|End|Dose / Unit|Route|Phase#P/T/F,
            widths=11 12 5 15 12 10 10 10 9 6,sort=ASTDT CMSEQ,
            note=Phase P/T/F = PREFL / ONTRTFL / FUPFL. Dashes mark missing components. Dates are source dates.);
    %end;
    %else %if &id=L030 %then %do;
        %event_list(fields=CMSEQ CMTRT CMDECOD CMCLAS CMDOSFRQ CMINDC,
            heads=Seq|Reported Drug|Dictionary Term|Class|Frequency|Indication,
            widths=12 12 5 15 13 16 10 17,sort=CMCLAS CMDECOD CMSEQ,
            note=ONTRTFL = Y. Class and dictionary terms are retained as supplied including UNCODED.);
    %end;
    %else %if &id=L031 %then %do;
        %event_list(fields=CMSEQ CMTRT CMDECOD CMSTDTC CMENDTC CMROUTE,
            heads=Seq|Reported Drug|Dictionary Term|Source Start|Source End|Route,
            widths=13 13 5 19 15 12 12 11,sort=ASTDT CMSEQ,
            note=PREFL = Y. Partial source dates are not completed for display.);
    %end;
    %else %do;
        %event_list(fields=CMSEQ CMTRT ASTDT ASTDTF AENDT AENDTF CMINDC,
            heads=Seq|Reported Drug|Start|Flag|End|Flag|Indication,
            widths=12 13 5 17 11 6 11 6 19,sort=ASTDT CMSEQ,
            note=FUPFL = Y. Analysis dates are followed by their imputation flags ASTDTF and AENDTF.);
    %end;
%mend;
