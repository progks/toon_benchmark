/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : t_mh.sas
 Purpose   : Summarize recorded medical history and affirmative assessments
 Input     : ADSL, ADMH
 Output    : RTF and QC datasets
**************************************************************************/
%macro event_t_mh;
    %local stem title;
    %if &id=T022 %then %do;
        %let stem=Medical-History; %let title=Medical History by System Organ Class and Preferred Term;
    %end;
    %else %if &id=T023 %then %do;
        %let stem=History-by-Sex; %let title=Medical History Subjects and Records by Sex;
    %end;
    %else %if &id=T024 %then %do;
        %let stem=History-Start; %let title=Medical History by Start Relative to First Dose;
    %end;
    %else %do;
        %let stem=History-End; %let title=Medical History by End Date Availability;
    %end;
    %event_begin(&stem,&title,filter=MHOCCUR='Y' or
        (MHPRESP ne 'Y' and missing(MHOCCUR) and not missing(MHTERM)));
    %let RowLabel=System Organ Class#  Preferred Term;
    %let Bodyftnote1=Includes reported history and affirmative responses. Negative or unanswered prespecified items are excluded.;
    %let Bodyftnote7=Missing coding is grouped as missing class or term. No diagnosis is inferred from an uncoded response.;
    %if &id=T023 %then %do;
        %let RowLabel=Sex / System Organ Class#  Preferred Term;
        %coded_tree(parent=MHBODSYS,term=MHDECOD,panel=SEX,paired=Y);
    %end;
    %else %do;
        %if &id=T024 or &id=T025 %then %do;
            data _tlf_sel;
                length timing $32;
                set _tlf_sel;
                %if &id=T024 %then %do;
                    if missing(ASTDY) or ASTDY=0 then timing='Unknown start';
                    else if ASTDY<0 then timing='Before dose';
                    else timing='On/after dose';
                %end;
                %else %do;
                    timing=ifc(missing(AENDT),'End date missing','End date recorded');
                %end;
            run;
            %if &id=T024 %then %let Bodyftnote3=ASTDY below 0 / at least 1 / missing or zero. Subjects may have records in multiple strata.;
            %else %let Bodyftnote3=Strata use AENDT availability. A missing end date does not establish an ongoing condition.;
        %end;
        %coded_tree(parent=MHBODSYS,term=MHDECOD);
    %end;
%mend;
