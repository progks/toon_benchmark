/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : l_exposure.sas
 Purpose   : List exposure parameters, adjustments and dosing intervals
 Input     : ADSL, ADEX
 Output    : RTF and QC datasets
**************************************************************************/
%macro event_l_exposure;
    %if &id=L010 or &id=L036 %then %do;
        %if &id=L010 %then %do;
            %event_begin(Adjustment-AE,AE-Related Dose Adjustment Assessments,
                filter=PARAMCD in ('ADJAE','TADJAE'));
            %let Bodyftnote2=ADJAE is an interval parameter. TADJAE is an overall parameter.;
        %end;
        %else %do;
            %event_begin(Adjustment-Details,Dose Adjustment Assessments by Parameter Level,
                filter=PARAMCD in ('ADJ','PADJ','TADJ'));
            %let Bodyftnote2=ADJ / PADJ / TADJ = interval / period / overall. No protocol violation is inferred.;
        %end;
        data _tlf_listin;
            set _tlf_sel;
            format ASTDT AENDT date9.;
        run;
        %event_list(fields=ASEQ PARAMCD EXSEQ ASTDT AENDT AVALC EXADJ,
            heads=Seq|Parameter|Interval Seq|Start|End|AVALC|Source Reason,
            widths=13 13 6 11 10 12 12 8 15,sort=PARAMCD ASTDT ASEQ,
            note=All selected parameter records are retained. A missing AVALC is unknown and does not mean No.);
    %end;
    %else %if &id=L039 %then %do;
        %event_begin(Dosing-Intervals,Administered Dose by Constant Dosing Interval,filter=PARAMCD='DOSE');
        data _tlf_listin;
            set _tlf_sel;
            format ASTDT AENDT date9. AVAL best16.;
        run;
        %event_list(fields=ASEQ EXSEQ ASTDT ASTDY AENDT AENDY AVAL EXROUTE,
            heads=Seq|Interval Seq|Start|Day|End|Day|Dose (mg)|Route,
            widths=12 13 6 8 11 6 11 6 12 15,sort=ASTDT EXSEQ ASEQ,
            note=One row per DOSE parameter record. Dose uses AVAL in mg. Dates and relative days are analysis values.);
    %end;
    %else %if &id=L040 %then %do; %dose_pairs; %end;
    %else %do; %exposure_wide; %end;
%mend;

%macro dose_pairs;
    %local bad;
    %event_begin(Planned-vs-Actual,Planned and Administered Doses by Interval,
        filter=PARAMCD in ('DOSE','PLDOSE'));
    proc sql noprint;
        select count(*) into :bad trimmed from
          (select USUBJID,EXSEQ,PARAMCD,count(*) as n from _tlf_sel
           group by USUBJID,EXSEQ,PARAMCD having missing(EXSEQ) or calculated n>1);
    quit;
    %if &bad %then %do;
        %fatal(L040 requires a nonmissing unique EXSEQ for each subject and interval parameter.);
    %end;
    proc sort data=_tlf_sel out=_tlf_intervals;
        by STUDYID USUBJID EXSEQ;
    run;
    data _tlf_listin;
        length pairing $14;
        merge _tlf_intervals(in=a where=(PARAMCD='DOSE') rename=(AVAL=actual ASEQ=actseq))
              _tlf_intervals(in=p where=(PARAMCD='PLDOSE')
                 rename=(AVAL=planned ASEQ=planseq ASTDT=pstart AENDT=pend EXSTDTC=psrcst EXENDTC=psrcen));
        by STUDYID USUBJID EXSEQ;
        if a and p then do;
            if ASTDT ne pstart or AENDT ne pend or EXSTDTC ne psrcst or EXENDTC ne psrcen then do;
                putlog 'ERROR: L040 interval dates conflict between DOSE and PLDOSE for the same EXSEQ.';
                abort cancel;
            end;
            pairing='Paired';
        end;
        else if a then pairing='Actual only';
        else do;
            pairing='Planned only'; ASTDT=pstart; AENDT=pend;
        end;
        format ASTDT AENDT date9. actual planned best16.;
        keep STUDYID USUBJID _TRTID _TRTLBL EXSEQ ASTDT AENDT actual planned pairing actseq planseq;
    run;
    %guard(Validating L040 interval dates);
    %event_list(fields=EXSEQ ASTDT AENDT planned actual pairing,
        heads=Interval Seq|Start|End|Planned (mg)|Actual (mg)|Pair Status,
        widths=14 14 9 12 12 13 13 13,sort=ASTDT EXSEQ,
        note=DOSE and PLDOSE matched on study / subject / EXSEQ with date checks. Pair status reflects records not values.);
%mend;

%macro exposure_wide;
    %if &id=L041 %then %do;
        %event_begin(Overall-Exposure,Overall Exposure per Safety Subject,
            filter=PARAMCD in ('TDOSE','TPDOSE','TDURD','TDOSINT'));
    %end;
    %else %do;
        %event_begin(Period-Exposure,Planned Dose and Exposure in Weeks 2 to 24 per Safety Subject,
            filter=PARAMCD in ('PPDOSE','PDURD','PDOSINT'));
    %end;
    %ex_unique;
    data _tlf_exvalues;
        length display $32;
        set _tlf_sel;
        if missing(AVAL) then display='[Missing]';
        else display=strip(put(AVAL,best16.));
    run;
    proc sort data=_tlf_exvalues; by USUBJID; run;
    proc transpose data=_tlf_exvalues out=_tlf_exwide(drop=_NAME_);
        by USUBJID;
        id PARAMCD;
        var display;
    run;
    proc sort data=_tlf_pop(keep=USUBJID _TRTID _TRTLBL) out=_tlf_safety; by USUBJID; run;
    data _tlf_listin;
        merge _tlf_safety(in=eligible) _tlf_exwide;
        by USUBJID;
        if eligible;
        array params[*] $ %if &id=L041 %then %do; TDOSE TPDOSE TDURD TDOSINT %end;
                          %else %do; PPDOSE PDURD PDOSINT %end; ;
        do k=1 to dim(params);
            if missing(params[k]) then params[k]='[No record]';
        end;
    run;
    %let Bodyftnote2=Values use AVAL. [No record] denotes an absent parameter row. [Missing] denotes a record without AVAL.;
    %if &id=L041 %then %do;
        %event_list(fields=TDOSE TPDOSE TDURD TDOSINT,
            heads=Total Dose (mg)|Planned (mg)|Duration (days)|Intensity (%),
            widths=18 16 17 17 16 16,
            note=Overall parameters TDOSE / TPDOSE / TDURD / TDOSINT.);
    %end;
    %else %do;
        %event_list(fields=PPDOSE PDURD PDOSINT,
            heads=Planned Dose (mg)|Duration (days)|Dose Intensity (%),
            widths=21 16 21 21 21,
            note=Period parameters PPDOSE / PDURD / PDOSINT. No overall parameters are substituted.);
    %end;
%mend;
