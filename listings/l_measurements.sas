/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : l_measurements.sas
 Purpose   : List vital signs, ECG, antibody and concentration records
 Input     : ADSL, ADAB, ADEG, ADPC, ADVS
 Output    : RTF and QC datasets
**************************************************************************/
%macro measure_l_measurements;
    %if &id=L034 or &id=L055 or &id=L056 %then %do; %wide_vitals; %return; %end;
    %if &id=L017 %then %do;
        %measure_begin(Supine-Vitals,Recumbent Blood Pressure and Pulse,params=SYSBP DIABP PULSE,
            filter=missing(DTYPE) and ATPT='AFTER LYING DOWN FOR 5 MINUTES');
    %end;
    %else %if &id=L018 %then %do;
        %measure_begin(Standing-Vitals,Standing Blood Pressure and Pulse at One and Three Minutes,params=SYSBP DIABP PULSE,
            filter=missing(DTYPE) and ATPT in ('AFTER STANDING FOR 1 MINUTE','AFTER STANDING FOR 3 MINUTES'));
    %end;
    %else %if &id=L025 %then %do;
        %measure_begin(Temperature,Temperature Measurements by Visit,params=TEMP,filter=missing(DTYPE));
    %end;
    %else %if &id=L019 %then %do;
        %measure_begin(ECG-Acquisitions,Individual ECG Acquisitions by Visit and Time Point,
            filter=missing(DTYPE) and not missing(EGSEQ));
    %end;
    %else %if &id=L020 %then %do;
        %measure_begin(ECG-Averages,Average ECG Measurements by Visit,filter=DTYPE='AVERAGE');
    %end;
    %else %if &id=L026 %then %do;
        %measure_begin(Postdose-Results,Postdose Xanomeline Samples and Quantitation Limits,params=XAN,
            filter=ANL02FL='Y' and missing(DTYPE) and index(upcase(ATPT),'POST-DOSE')>0);
    %end;
    %else %if &id=L043 %then %do;
        %measure_begin(Binding-Antibody,Binding Antibody Titers and Interpreted Sample Results,params=BABXANOM RESULT1);
    %end;
    %else %do;
        %measure_begin(Neutralizing-Antibody,Neutralizing Antibody Measurements and Interpretations,params=NABXANOM RESULT2);
    %end;
    data _tlf_listin;
        set _tlf_sel;
        format AVAL best16.;
        %if &domain=ADVS or &domain=ADEG %then %do;
            length visitlabel $60;
            visitlabel=coalescec(AVISIT,VISIT,'[Unassigned]');
            format ADT date9.;
        %end;
        %if &domain=ADPC %then %do;
            length original analysis $60;
            original=catx(' ',PCORRES,PCORRESU);
            analysis=catx(' ',ifc(missing(AVAL),'[Missing]',strip(put(AVAL,best16.))),AVALU);
            format ALLOQ PCLLOQ best16.;
        %end;
        %if &domain=ADAB %then %do;
            length derivation $12;
            derivation=coalescec(DTYPE,'-');
        %end;
    run;
    %if &id=L017 or &id=L018 %then %do;
        %event_list(fields=ASEQ visitlabel VSDTC ATPT PARAMCD AVAL,
            heads=Seq|Visit|Source Date|Analysis Time Point|Measure|Value,
            widths=12 12 6 14 12 23 10 11,sort=VISITNUM ADT ATPTN PARAMCD ASEQ,
            note=SYSBP and DIABP in mmHg. PULSE in beats/min. Original VSDTC has date precision. No clock time inferred.);
    %end;
    %else %if &id=L025 %then %do;
        %event_list(fields=ASEQ visitlabel VSDTC ADT AVAL,
            heads=Seq|Visit|Source Collection|Analysis Date|Temperature (C),
            widths=15 14 7 18 16 15 15,sort=VISITNUM ADT VSDTC ASEQ,
            note=Individual visit assessments only. VSDTC retains available precision. These are not diary records.);
    %end;
    %else %if &id=L019 %then %do;
        %event_list(fields=ASEQ EGSEQ visitlabel EGDTC ATPT PARAMCD EGORRES EGORRESU,
            heads=Seq|ECG Seq|Visit|Source Date|Time Point|Test|Source Result|Unit,
            widths=11 12 5 6 12 11 17 8 10 8,sort=VISITNUM ADTM ATPTN EGSEQ ASEQ,
            note=Individual source acquisitions with EGSEQ and blank DTYPE. No visit averages or rederived intervals.);
    %end;
    %else %if &id=L020 %then %do;
        %event_list(fields=ASEQ visitlabel ADT PARAM AVAL,
            heads=Seq|Visit|Analysis Date|ECG Parameter|Average,
            widths=13 13 6 15 12 28 13,sort=ADT AVISITN PARAMCD ASEQ,
            note=Only DTYPE = AVERAGE. Unassigned indicates no available visit label. No individual acquisitions are added.);
    %end;
    %else %if &id=L026 %then %do;
        %event_list(fields=ASEQ PCSPEC AVISIT ATPT PCDTC original PCLLOQ analysis ALLOQ,
            heads=Seq|Specimen|Day|Planned Time|Collection|Original|Source LLOQ|Analysis|Analysis LLOQ,
            widths=11 12 5 8 6 11 13 11 6 10 7,sort=PCSPEC AVISITN ATPTN PCDTC ASEQ,
            note=Original postdose XAN (ANL02FL = Y). LLOQ uses the associated result unit. No half-limit substitution.);
    %end;
    %else %do;
        %let Bodyftnote2=RESULT1 and RESULT2 are interpretations. Assay results and interpretations are separate parameter rows.;
        %event_list(fields=ASEQ AVISIT ATPT ISDTC PARAMCD derivation AVAL AVALC ISSTRESC,
            heads=Seq|Visit|Time Point|Sample Collection|Parameter|Type|Numeric|Character|Source Result,
            widths=11 12 5 8 8 13 9 6 8 10 10,sort=AVISITN ISDTC ATPT PARAMCD ASEQ,
            note=Type = DTYPE or dash if blank. BABXANOM is in titer units. Character results are not converted to zero.);
    %end;
%mend;

%macro wide_vitals;
    %local keys;
    %if &id=L034 %then %do;
        %measure_begin(Baseline-Body,Baseline Anthropometric Measurements,params=HEIGHT WEIGHT BMI BSA,filter=ABLFL='Y');
        %let keys=USUBJID;
        %measure_unique(ds=_tlf_sel,by=USUBJID PARAMCD);
    %end;
    %else %do;
        %if &id=L055 %then %do;
            %measure_begin(Hemodynamic-Profile,Hemodynamic Profile by Position and Visit,
                params=SYSBP DIABP MAP PULSE,filter=missing(DTYPE));
        %end;
        %else %do;
            %measure_begin(Body-Profile,Weight Body Indices and Temperature by Visit,
                params=WEIGHT BMI BSA TEMP,filter=missing(DTYPE));
        %end;
        %let keys=USUBJID ADT VISITNUM VISIT AVISIT ATPT;
    %end;
    proc sort data=_tlf_sel out=_tlf_align; by &keys PARAMCD ASEQ; run;
    data _tlf_tag;
        set _tlf_align;
        by &keys PARAMCD;
        repeat=not (first.PARAMCD and last.PARAMCD);
    run;
    proc sort data=_tlf_tag; by &keys descending repeat ASEQ; run;
    data _tlf_tag;
        set _tlf_tag;
        by &keys;
        retain separate rowkey;
        %if &id=L034 %then %do; if first.USUBJID then do; %end;
        %else %do; if first.ATPT then do; %end;
            separate=repeat; rowkey=ASEQ;
        end;
        if separate then rowkey=ASEQ;
        length shown $32;
        if missing(AVAL) then shown='[Missing]';
        else shown=strip(put(AVAL,best16.));
    run;
    proc sort data=_tlf_tag; by &keys rowkey _TRTID _TRTLBL separate; run;
    proc transpose data=_tlf_tag out=_tlf_listin(drop=_NAME_);
        by &keys rowkey _TRTID _TRTLBL separate;
        id PARAMCD;
        var shown;
    run;
    data _tlf_listin;
        set _tlf_listin;
        array values[*] $
            %if &id=L034 %then %do; HEIGHT WEIGHT BMI BSA %end;
            %else %if &id=L055 %then %do; SYSBP DIABP MAP PULSE %end;
            %else %do; WEIGHT BMI BSA TEMP %end; ;
        do idx=1 to dim(values);
            if missing(values[idx]) then values[idx]='[No record]';
        end;
        %if &id ne L034 %then %do;
            length visitlabel $60;
            visitlabel=coalescec(AVISIT,VISIT,'[Unassigned]');
            if separate then visitlabel=catx(' ',visitlabel,'(single)');
            format ADT date9.;
        %end;
    run;
    %let Bodyftnote2=Key is a contributing ASEQ. [No record] indicates an absent parameter. [Missing] indicates a missing value.;
    %if &id ne L034 %then %let Bodyftnote3=Aligned within date / visit / time point. Ambiguous repeat groups remain separate (single).;
    %if &id=L034 %then %do;
        %event_list(fields=rowkey HEIGHT WEIGHT BMI BSA,heads=Key|Height (cm)|Weight (kg)|BMI (kg/m2)|BSA (m2),
            widths=16 14 8 15 15 16 16,sort=rowkey,note=One baseline value per parameter and subject using ABLFL = Y.);
    %end;
    %else %if &id=L055 %then %do;
        %event_list(fields=rowkey visitlabel ADT ATPT SYSBP DIABP MAP PULSE,
            heads=Key|Visit|Date|Time Point|SYSBP|DIABP|MAP|Pulse,
            widths=11 12 5 12 10 18 8 8 8 8,sort=ADT VISITNUM ATPT rowkey,
            note=Non-average assessments. Blood pressure and MAP in mmHg. Pulse in beats/min.);
    %end;
    %else %do;
        %event_list(fields=rowkey visitlabel ADT ATPT WEIGHT BMI BSA TEMP,
            heads=Key|Visit|Date|Time Point|Weight (kg)|BMI (kg/m2)|BSA (m2)|Temp (C),
            widths=11 12 5 12 10 10 10 10 10 10,sort=ADT VISITNUM ATPT rowkey,
            note=Measurements with blank DTYPE. No time point is inferred when ATPT is absent.);
    %end;
%mend;
