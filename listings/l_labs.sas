/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : l_labs.sas
 Purpose   : List laboratory results including derived records and their types
 Input     : ADSL, ADLB
 Output    : RTF and QC datasets
**************************************************************************/
%macro measure_l_labs;
    %if &id=L021 %then %do;
        %measure_begin(Hematology,Hematology Results by Visit,filter=LBCAT='HEMATOLOGY');
    %end;
    %else %if &id=L022 %then %do;
        %measure_begin(Abnormal-Hematology,Hematology Results Outside the Reference Range,
            filter=LBCAT='HEMATOLOGY' and ANRIND in ('HIGH','LOW'));
    %end;
    %else %if &id=L023 %then %do;
        %measure_begin(Chemistry,Chemistry Results by Visit,filter=LBCAT='CHEMISTRY');
    %end;
    %else %if &id=L024 %then %do;
        %measure_begin(Abnormal-Chemistry,Chemistry Results Outside the Reference Range,
            filter=LBCAT='CHEMISTRY' and ANRIND in ('HIGH','LOW'));
    %end;
    %else %if &id=L046 %then %do;
        %measure_begin(Urinalysis,Urinalysis Results by Visit,filter=LBCAT='URINALYSIS');
    %end;
    %else %do;
        %measure_begin(Liver-Tests,Liver Chemistry Results Relative to the Upper Limit of Normal,params=ALT AST BILI ALKPH);
    %end;
    data _tlf_listin;
        length origin $12 original result $64 limits $48;
        set _tlf_sel;
        origin=coalescec(DTYPE,'-');
        if not missing(LBORRES) then original=catx(' ',LBORRES,LBORRESU);
        if not missing(AVALC) then result=AVALC;
        else if not missing(AVAL) then result=catx(' ',put(AVAL,best16.),LBSTRESU);
        limits=catx(' to ',ifc(missing(ANRLO),'?',strip(put(ANRLO,best12.))),
                           ifc(missing(ANRHI),'?',strip(put(ANRHI,best12.))));
        format ANRHI R2ANRHI best12.;
    run;
    %let Bodyftnote2=Type is DTYPE (- if blank). LOV / MAXIMUM / MINIMUM are summaries, not additional sample collections.;
    %let Bodyftnote3=Results use AVALC or AVAL and available standard units. Original shows LBORRES with its original unit.;
    %if &id=L047 %then %do;
        %event_list(fields=ASEQ AVISIT origin LBDTC PARAMCD result ANRHI R2ANRHI,
            heads=Seq|Visit|Type|Source Date|Test|Result|ULN|Ratio to ULN,
            widths=11 12 5 12 9 12 8 13 8 10,sort=AVISITN PARAMCD ADT ASEQ,
            note=ULN is the analysis upper reference limit ANRHI. Ratio uses R2ANRHI without substituting for missing limits.);
    %end;
    %else %if &id=L022 or &id=L024 %then %do;
        %event_list(fields=ASEQ AVISIT origin PARAMCD result limits BNRIND ANRIND,
            heads=Seq|Visit|Type|Test|Result|Range|Baseline|Status,
            widths=11 12 5 12 9 8 12 13 9 9,sort=AVISITN PARAMCD ADT ASEQ,
            note=ANRIND = HIGH or LOW. Baseline is BNRIND. Range is ANRLO to ANRHI. A question mark denotes a missing limit.);
    %end;
    %else %do;
        %event_list(fields=ASEQ AVISIT origin PARAMCD original result limits ANRIND,
            heads=Seq|Visit|Type|Test|Original|Result|Range|Status,
            widths=11 12 5 12 9 8 11 12 13 7,sort=AVISITN PARAMCD ADT ASEQ,
            note=All category records. Range is ANRLO to ANRHI in analysis units. A question mark denotes a missing limit.);
    %end;
%mend;
