/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : l_ae.sas
 Purpose   : List safety population adverse events
 Input     : ADSL, ADAE
 Output    : RTF and QC datasets
**************************************************************************/
%macro L011;
    %begin(id=L011,kind=LISTING,stem=L011-Adverse-Events,
        title=Adverse Events,source=ADSL and ADAE);
    %check(ds=adam.adae,chars=AESTDTC AEENDTC AEREL);
    %if not &_ok %then %do; %mark(BLOCKED); %return; %end;
    %ae_input;
    %if not &_ok %then %do; %mark(BLOCKED); %return; %end;
    proc sort data=_tlf_aeall out=qc.L011source; by _TRTID USUBJID AESEQ; run;
    %Listing_Layout(n=10);
    %LCol(i=1,head=Actual Treatment,width=15);
    %LCol(i=2,head=Subject Identifier,width=11);
    %LCol(i=3,head=AE#Seq,width=4,align=r);
    %LCol(i=4,head=System Organ Class / Preferred Term,width=23);
    %LCol(i=5,head=Start Date/Time,width=8,align=l);
    %LCol(i=6,head=End Date/Time,width=8,align=l);
    %LCol(i=7,head=Severity,width=6);
    %LCol(i=8,head=Serious / TEAE,width=7,align=c);
    %LCol(i=9,head=Causality,width=7);
    %LCol(i=10,head=Outcome,width=11);
    data _tlf_list;
        length C1-C10 $2000;
        set qc.L011source;
        TRTORD=_TRTID; ROWNUM=_n_;
        C1=_TRTLBL; C2=USUBJID; C3=strip(put(AESEQ,best12.));
        C4=catx(' / ',coalescec(strip(AEBODSYS),'[Uncoded SOC]'),
                          coalescec(strip(AEDECOD),'[Uncoded PT]'));
        C5=AESTDTC; C6=AEENDTC;
        C7=coalescec(strip(AESEV),'[Missing]');
        C8=catx(' / ',coalescec(strip(AESER),'[blank]'),coalescec(strip(TRTEMFL),'[blank]'));
        C9=coalescec(strip(AEREL),'[Missing]');
        C10=coalescec(strip(AEOUT),'[Missing]');
        keep TRTORD USUBJID ROWNUM C1-C10;
    run;
    %let Bodyftnote1=%str(All ADAE records for safety subjects are listed, including non-treatment-emergent events. No event de-duplication.);
    %let Bodyftnote2=%str(Start/end dates are source AESTDTC/AEENDTC strings; partial dates and times are retained without imputation.);
    %let Bodyftnote3=%str(Serious / TEAE displays AESER / TRTEMFL. Causality and outcome use AEREL and AEOUT as supplied.);
    %let Bodyftnote4=%str(Coding is shown as SOC / PT. Repeated treatment/subject keys may be suppressed within a page.);
    %Finish_Listing;
%mend;
