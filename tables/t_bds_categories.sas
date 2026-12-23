/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : t_bds_categories.sas
 Purpose   : Summarize laboratory shifts and antibody classifications
 Input     : ADSL, ADAB, ADLB
 Output    : RTF and QC datasets
**************************************************************************/
%macro measure_t_bds_categories;
    %local params title rule;
    %let rule=1;
    %if &domain=ADLB %then %do;
        %if &id=T069 %then %do; %let params=ALT AST BILI ALKPH; %let title=Liver Chemistry; %end;
        %else %if &id=T070 %then %do; %let params=HGB WBC PLAT; %let title=Hematology; %end;
        %else %do; %let params=CREAT BUN SODIUM POTAS; %let title=Renal Function and Electrolytes; %end;
        %measure_begin(Laboratory-Shifts,&title - Reference Range Shifts from Baseline,
            params=&params,filter=ANL01FL='Y' and AVISIT=:'Week ' and ABLFL ne 'Y'
            and DTYPE not in ('LOV','MINIMUM','MAXIMUM'));
        %measure_unique(ds=_tlf_sel,by=USUBJID PARAMCD AVISIT);
        data _tlf_range;
            length item $100;
            item='LOW'; output;
            item='NORMAL'; output;
            item='HIGH'; output;
        run;
        data _tlf_classes;
            length section $300 category $100;
            set _tlf_sel;
            section=catx(' / ',PARAM,AVISIT,catx(' ','Baseline:',coalescec(BNRIND,'[Missing]')));
            category=coalescec(ANRIND,'[Missing]'); seq=AVISITN; coded=.;
        run;
        %let RowLabel=Parameter / Visit / Baseline#  Visit Range Status;
        %let Bodyftnote1=Scheduled postbaseline weeks with ANL01FL = Y. Last / minimum / maximum summary records are excluded.;
        %let Bodyftnote2=BNRIND defines the baseline stratum. ANRIND is the visit status. Missing classifications are retained.;
    %end;
    %else %do;
        %if &id=T106 %then %do; %let params=BFLAG1; %let title=Baseline Anti-Drug Antibody Status; %end;
        %else %if &id=T107 %then %do; %let params=ADASTAT1; %let title=Overall Anti-Drug Antibody Status; %end;
        %else %if &id=T108 %then %do; %let params=NABSTAT1; %let title=Neutralizing Antibody Status in Subjects with Records; %end;
        %else %if &id=T109 %then %do; %let params=INDUCD1 ENHANC1; %let title=Treatment-Induced and Enhanced Antibodies; %end;
        %else %if &id=T110 %then %do; %let params=PERSADA1 TRANADA1; %let title=Persistent and Transient Antibodies; %end;
        %else %if &id=T111 %then %do; %let params=EMERPOS1 EMERNEG1; %let title=Treatment-Emergent Positive and Negative Indicators; %end;
        %else %if &id=T112 %then %do; %let params=TRUNAFF1 NOTRREL1; %let title=Treatment-Unaffected and Unrelated Antibody Indicators; %end;
        %else %if &id=T115 %then %do; %let params=ADASTTV1; %let title=Antibody Status by Visit and Derivation; %end;
        %else %if &id=T116 %then %do; %let params=PBFLAGV1; %let title=Postbaseline Antibody Positivity by Visit; %end;
        %else %if &id=T117 %then %do; %let params=TFLAGV1; %let title=Treatment-Related Antibody Flags by Postbaseline Visit; %end;
        %else %if &id=T118 %then %do; %let params=RESULT1 RESULT2; %let title=Interpreted Antibody Results by Sample and Visit; %end;
        %else %if &id=T123 %then %do; %let params=ADASTAT1; %let title=Antibody Status by Sex; %end;
        %else %if &id=T124 %then %do; %let params=ADASTAT1; %let title=Antibody Status by Age Group; %end;
        %else %do; %let params=ADASTTV1; %let title=Visit Antibody Status by Baseline Response; %end;
        %if &id=T116 or &id=T117 %then %let rule=AVISIT in ('WEEK 2','WEEK 24') and ABLFL ne 'Y';
        %measure_begin(Antibody-Status,&title,params=&params,filter=&rule);
        %if &id=T118 %then %do;
            %measure_unique(ds=_tlf_sel,by=USUBJID PARAMCD ISSEQ,required=ISSEQ);
        %end;
        %else %do;
            %measure_unique(ds=_tlf_sel,by=USUBJID PARAMCD AVISIT);
        %end;
        %if &id=T125 %then %do;
            data _tlf_bflag;
                set &src(where=(PARAMCD='BFLAG1') keep=USUBJID PARAMCD AVALC);
            run;
            %measure_unique(ds=_tlf_bflag,by=USUBJID);
            proc sql;
                create table _tlf_joined as
                select a.*,b.AVALC as baseflag,b.USUBJID as basekey
                from _tlf_sel as a left join _tlf_bflag as b on a.USUBJID=b.USUBJID;
            quit;
        %end;
        data _tlf_classes;
            length section $300 category $100;
            %if &id=T125 %then %do;
                set _tlf_joined;
                if missing(basekey) then do; putlog 'ERROR: Missing BFLAG1 record for T125.'; abort cancel; end;
            %end;
            %else %do; set _tlf_sel; %end;
            seq=AVISITN;
            section=catx(' / ',PARAMCD,AVISIT);
            if AVISIT ne 'OVERALL' then section=catx(' / ',section,coalescec(DTYPE,'No DTYPE'));
            %if &id=T123 %then %do; section=catx(' / ',section,catx(' ','Sex:',_sex)); %end;
            %if &id=T124 %then %do; section=catx(' / ',section,catx(' ','Age:',_ageg)); %end;
            %if &id=T125 %then %do; section=catx(' / ',section,catx(' ','Baseline:',coalescec(baseflag,'[Missing]'))); %end;
            category=coalescec(AVALC,'[Missing]');
            coded=not missing(AVAL) and not missing(AVALC);
        run;
        %let RowLabel=Parameter / Stratum#  Recorded Result;
        %let Bodyftnote1=Original AVALC categories. Each parameter is analyzed separately. No negative result is inferred from absence.;
        %if &id=T106 or &id=T116 or &id=T117 %then %do;
            %let Bodyftnote2=Evaluable requires both numeric AVAL and a recorded AVALC. This row overlaps the original categories.;
        %end;
        %if &id=T125 %then %let Bodyftnote2=Baseline is the unique BFLAG1 record per subject. Missing baseline responses form a separate category.;
        %if &id=T118 %then %let Bodyftnote2=RESULT1 = binding antibody. RESULT2 = neutralizing antibody. Count each sample once per assay.;
    %end;
    data _tlf_catfacts;
        set _tlf_classes;
        length item $100;
        do COLID=_TRTID,&_NCOL;
            ord=0; item=' '; output;
            %if &id=T106 or &id=T116 or &id=T117 %then %do;
                if coded then do; ord=1; item='Evaluable'; output; end;
            %end;
            ord=2; item=category; output;
        end;
        keep PARAMCD seq section item ord COLID;
    run;
    proc sql;
        create table _tlf_freq as
        select section,item,ord,COLID,count(*) as n from _tlf_catfacts group by section,item,ord,COLID;
        create table _tlf_catrows as
        select distinct PARAMCD,seq,section,ord,item from _tlf_catfacts
        %if &id=T106 or &id=T116 or &id=T117 %then %do;
            union select distinct PARAMCD,seq,section,1 as ord,'Evaluable' as item from _tlf_catfacts
        %end;
        %if &domain=ADLB %then %do;
            union select h.PARAMCD,h.seq,h.section,2 as ord,r.item
            from (select distinct PARAMCD,seq,section from _tlf_catfacts) as h cross join _tlf_range as r
        %end;
        order by PARAMCD,seq,section,ord,item;
    quit;
    data _tlf_map;
        set _tlf_catrows;
        by PARAMCD seq section;
        if first.section then do; SOCN+1; ROWNUM=0; end;
        else ROWNUM+1;
    run;
    proc sql;
        create table qc.&id.counts as
        select r.*,d.COLID,coalesce(c.n,0) as n,coalesce(h.n,0) as denom
        from _tlf_map as r cross join _tlf_den as d
        left join _tlf_freq as c on r.section=c.section and r.ord=c.ord and r.item=c.item and d.COLID=c.COLID
        left join _tlf_freq as h on r.section=h.section and h.ord=0 and d.COLID=h.COLID;
    quit;
    %let SpanLabel=Subjects - n (%);
    %let Bodyftnote3=Section heading counts subjects with a record. Percentages use that section count, not the safety header N.;
    %if &id=T118 %then %do;
        %let SpanLabel=Samples - m (%);
        %let Bodyftnote3=Header N counts safety subjects. Each section shows samples with records. Percentages use that sample count.;
    %end;
    %measure_class_checks;
    %measure_finish_counts;
%mend;

%macro measure_finish_counts;
    data _tlf_cells;
        length TXTVar $1000 STATTYPE $12 VALUE $60;
        set qc.&id.counts;
        if ROWNUM=0 then do; RTYPE=1; TXTVar=section; end;
        else do; RTYPE=2; TXTVar='  '||strip(item); end;
        STATTYPE='TEXT';
        if n>denom then do; putlog 'ERROR: Invalid subgroup numerator ' n= denom=; abort cancel; end;
        %if &id=T073 or &id=T075 %then %do;
            if denom=0 then VALUE='0/0 (NE)';
            else VALUE=catx(' ',cats(n,'/',denom),cats('(',put(100*n/denom,6.1),'%)'));
        %end;
        %else %do;
            if ROWNUM=0 then VALUE=strip(put(n,best12.));
            else if denom=0 then VALUE='0 (NE)';
            else VALUE=catx(' ',put(n,best12.),cats('(',put(100*n/denom,6.1),'%)'));
        %end;
        keep SOCN ROWNUM COLID RTYPE TXTVar STATTYPE VALUE;
    run;
    %let Bodyftnote4=NE = No denominator for this stratum and treatment.;
    %Finish_Table;
%mend;
