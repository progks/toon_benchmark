/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : l_ae_special.sas
 Purpose   : List adverse events meeting report-specific criteria
 Input     : ADSL, ADAE
 Output    : RTF and QC datasets
**************************************************************************/
%macro event_l_ae_special;
    %local label rule fields heads widths note;
    %if &id=L001 or &id=L002 %then %do;
        %let rule=AESER='Y'; %let label=Serious Adverse Events and Criterion Flags;
        %if &id=L002 %then %let label=Serious Adverse Event Timelines;
    %end;
    %else %if &id=L003 %then %do; %let rule=AESHOSP='Y'; %let label=Events with Hospitalization Flag; %end;
    %else %if &id=L004 %then %do; %let rule=AESLIFE='Y'; %let label=Events with Life-Threatening Flag; %end;
    %else %if &id=L005 %then %do; %let rule=AEOUT='NOT RECOVERED/NOT RESOLVED'; %let label=Events Reported as Unresolved; %end;
    %else %if &id=L006 %then %do; %let rule=missing(AENDT); %let label=Events Missing Analysis End Date; %end;
    %else %if &id=L007 %then %do; %let rule=AESEV='SEVERE' and not missing(ADURN); %let label=Severe Events with Known Duration; %end;
    %else %if &id=L008 %then %do; %let rule=AESEV='SEVERE' and missing(ADURN); %let label=Severe Events Missing Duration; %end;
    %else %if &id=L009 %then %do; %let rule=_status='DISCONTINUED' and TRTEMFL='Y'; %let label=TEAEs in Subjects Who Discontinued; %end;
    %else %if &id=L012 %then %do; %let rule=missing(TRTEMFL); %let label=Events with Blank Treatment-Emergent Flag; %end;
    %else %if &id=L013 %then %do; %let rule=TRTEMFL='Y' and AESER='Y'; %let label=Serious Treatment-Emergent Events; %end;
    %else %if &id=L014 %then %do; %let rule=TRTEMFL='Y' and AESEV='SEVERE'; %let label=Severe Treatment-Emergent Events; %end;
    %else %do; %let rule=AESDTH='Y'; %let label=Events with Death Criterion Flag; %end;
    %event_begin(AE-Details,&label,filter=&rule);
    data _tlf_listin;
        length criteria $40 review $20;
        set _tlf_sel;
        format ASTDT AENDT _firstdose _lastdose date9. LDOSEDTM datetime16.;
        criteria=catx('/',coalescec(AESHOSP,'-'),coalescec(AESLIFE,'-'),coalescec(AESDTH,'-'),
                          coalescec(AESDISAB,'-'),coalescec(AESCONG,'-'),coalescec(AESCAN,'-'),coalescec(AESOD,'-'));
        if AESDTH='Y' then do;
            if AESER ne 'Y' or AEOUT ne 'FATAL' then review='Check flags';
            else review='Concordant';
        end;
    run;
    %let note=Selection: &rule.. TE = TRTEMFL. A blank TE does not imply a pretreatment event.;
    %if &id=L001 or &id=L003 or &id=L004 %then %do;
        %let fields=AESEQ AEDECOD AESTDTC AESEV AESER criteria TRTEMFL;
        %let heads=Seq|Preferred Term|Source Start|Severity|Serious|Flags#H/L/D/I/C/T/O|TE;
        %let widths=13 13 5 19 12 10 7 16 5;
        %let Bodyftnote2=H/L/D/I/C/T/O = AESHOSP / AESLIFE / AESDTH / AESDISAB / AESCONG / AESCAN / AESOD. A dash denotes missing.;
        %let Bodyftnote3=Flags are shown independently as recorded. They do not represent a count of healthcare visits.;
    %end;
    %else %if &id=L002 %then %do;
        %let fields=AESEQ AEDECOD ASTDT ASTDTF AENDT AENDTF _firstdose LDOSEDTM AEOUT;
        %let heads=Seq|Preferred Term|Start|Flag|End|Flag|First Dose|Last Dose Time|Outcome;
        %let widths=11 12 4 13 9 4 9 4 9 12 13;
        %let Bodyftnote2=Analysis dates are followed by their imputation flags (ASTDTF / AENDTF). Dose fields: TRTSDT and LDOSEDTM.;
    %end;
    %else %if &id=L007 %then %do;
        %let fields=AESEQ AEDECOD AESTDTC AEENDTC ADURN ADURU AEOUT;
        %let heads=Seq|Preferred Term|Source Start|Source End|Duration|Unit|Outcome;
        %let widths=12 13 5 18 11 11 8 7 15;
    %end;
    %else %if &id=L015 %then %do;
        %let fields=AESEQ AEDECOD AESTDTC AESDTH AESER AEOUT review;
        %let heads=Seq|Preferred Term|Source Start|Death|Serious|Outcome|Flag Review;
        %let widths=13 13 5 19 12 6 7 14 11;
        %let Bodyftnote2=Check flags indicates AESER other than Y or AEOUT other than FATAL. No source flag is overwritten.;
    %end;
    %else %do;
        %let fields=AESEQ AEDECOD AESTDTC AEENDTC AESEV AESER TRTEMFL AEOUT;
        %let heads=Seq|Preferred Term|Source Start|Source End|Severity|Serious|TE|Outcome;
        %let widths=12 12 5 18 11 11 9 6 5 11;
        %let Bodyftnote2=Source dates are shown as supplied. Missing duration or end date does not establish an ongoing event.;
        %if &id=L009 %then %let note=ADSL.EOSSTT = DISCONTINUED and TRTEMFL = Y. A TEAE need not be the reason for discontinuation.;
    %end;
    %event_list(fields=&fields,heads=&heads,widths=&widths,sort=ASTDT AENDT LDOSEDTM AEOUT AESEQ,note=&note);
%mend;
