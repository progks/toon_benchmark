/**************************************************************************
 Dummy183 SAS v1.0 | CDISCPILOT01 | SAS 9.4
 Program   : grouped.sas
 Purpose   : Build grouped incidence, coded hierarchies and numeric summaries
**************************************************************************/
/* One fact per contribution to a row. A blank item identifies the parent. */
%macro fact_vars;
    length _panel $80 _section _item $200;
    _panel='All'; _ord=1; _rank=1; _m=1;
    keep _panel _ord _section _rank _item USUBJID _TRTID _m;
%mend;

%macro grouped_counts(panel=,paired=N,seed=N,event=N);
    %local nr;
    %guard(Preparing &id contributions);
    %nobs(_tlf_fact,nr);
    %if not &_ok %then %do; %fatal(%superq(_reason)); %end;
    %if &nr=0 and &seed=N %then %do;
        %Finish_Table;
        %return;
    %end;
    data _tlf_labels;
        set _tlf_fact(keep=_panel _ord _section _rank _item)
            %if &seed=Y %then %do; _tlf_seed(keep=_panel _ord _section _rank _item) %end;
        ;
        if not missing(_item) then output;
        _rank=0; _item=' '; output;
    run;
    proc sort data=_tlf_labels nodupkey;
        by _panel _ord _section _rank _item;
    run;
    data _tlf_map;
        length TXTVar $1000;
        set _tlf_labels;
        by _panel _ord _section;
        if first._section then do;
            SOCN+1; ROWNUM=0; RTYPE=1;
            if _panel='All' then TXTVar=_section;
            else TXTVar=catx(': ',_panel,_section);
        end;
        else do;
            ROWNUM+1; RTYPE=2; TXTVar='  '||strip(_item);
        end;
    run;
    data _tlf_base;
        length _panel $80;
        set _tlf_pop;
        %if %length(&panel) %then %do;
            _panel=coalescec(strip(&panel),'[Missing]');
        %end;
        %else %do; _panel='All'; %end;
        COLID=_TRTID; output; COLID=&_NCOL; output;
        keep USUBJID COLID _panel;
    run;
    data _tlf_expanded;
        set _tlf_fact;
        COLID=_TRTID; output; COLID=&_NCOL; output;
    run;
    proc sql;
        create table _tlf_byrow as
        select _panel,_section,_item,COLID,count(distinct USUBJID) as n,sum(_m) as m
        from _tlf_expanded group by _panel,_section,_item,COLID;
        create table _tlf_byarm as
        %if &event=Y %then %do;
            select _panel,COLID,sum(_m) as denom from _tlf_expanded group by _panel,COLID
        %end;
        %else %do;
            select _panel,COLID,count(*) as denom from _tlf_base group by _panel,COLID
        %end;
        ;
        create table qc.&id.counts as
        select r.*,d.COLID,coalesce(b.denom,0) as denom,coalesce(x.n,0) as n,coalesce(x.m,0) as m,
               (r.RTYPE=2 or not missing(h._section)) as SHOWSTAT
        from _tlf_map as r cross join _tlf_den as d
        left join _tlf_byarm as b on b.COLID=d.COLID
          %if %length(&panel) or &event=Y %then %do; and b._panel=r._panel %end;
        left join _tlf_byrow as x on r._panel=x._panel and r._section=x._section
          and r._item=x._item and x.COLID=d.COLID
        left join (select distinct _panel,_section from _tlf_byrow where missing(_item)) as h
          on h._panel=r._panel and h._section=r._section
        order by r.SOCN,r.ROWNUM,d.COLID;
    quit;
    %guard(Counting &id rows);
    data _tlf_cells;
        length VALUE $60 STATTYPE $12;
        set qc.&id.counts;
        STATTYPE='TEXT'; VALUE=' ';
        if SHOWSTAT then do;
            %if &event=Y %then %do; numerator=m; %end;
            %else %do; numerator=n; %end;
            if numerator>denom or numerator<0 then do;
                putlog 'ERROR: Count outside denominator ' SOCN= ROWNUM= COLID= numerator= denom=;
                abort cancel;
            end;
            if denom=0 then VALUE='0/0 (NE)';
            else do;
                %if %length(&panel) or &event=Y %then %do;
                    VALUE=catx(' ',cats(numerator,'/',denom),cats('(',put(100*numerator/denom,6.1),'%)'));
                %end;
                %else %do;
                    STATTYPE='NPCT';
                    VALUE=catx(' ',put(numerator,best12.),cats('(',put(100*numerator/denom,6.1),'%)'));
                %end;
            end;
        end;
        keep SOCN ROWNUM RTYPE TXTVar STATTYPE COLID VALUE;
    run;
    %if &paired=Y and &id ne T096 %then %do;
        data _tlf_records;
            set qc.&id.counts;
            if not SHOWSTAT then m=.;
        run;
        proc transpose data=_tlf_records out=_tlf_eventwide(drop=_name_) prefix=EV;
            by SOCN ROWNUM;
            id COLID;
            var m;
        run;
        %let Bodyftnote5=m = Number of contributing source records. A subject can contribute more than one record.;
    %end;
    %let SpanLabel=Subjects - n (%);
    %let Bodyftnote6=n = Distinct subjects within a row. Percentages use the safety column N. Total is pooled independently.;
    %if %length(&panel) %then %do;
        %let SpanLabel=Subjects - n/N (%);
        %let Bodyftnote6=Header N is the safety total. Cells use n/N within &panel and treatment. NE = No denominator.;
    %end;
    %if &event=Y %then %do;
        %let SpanLabel=Events - m/M (%);
        %let Bodyftnote6=Header N counts safety subjects. M is the number of selected events in the column. NE = No events.;
    %end;
    %event_count_checks;
    %if &id=T096 %then %do; %criterion_columns; %end;
    %else %do; %Finish_Table(paired=&paired); %end;
%mend;

/* Parent totals are separate contributions, not sums of deduplicated children. */
%macro coded_tree(parent=,term=,panel=,paired=N,common=N);
    data _tlf_coded;
        length _section _item $200;
        set _tlf_sel;
        %if &parent=CMROUTE %then %do;
            _section=coalescec(strip(&parent),'[Missing route]');
        %end;
        %else %if &parent=AEREL %then %do;
            _section=coalescec(strip(&parent),'[Missing relationship]');
        %end;
        %else %do;
            _section=coalescec(strip(&parent),'[Missing class]');
        %end;
        %if &term=AEREL %then %do; _item=coalescec(strip(&term),'[Missing relationship]'); %end;
        %else %do; _item=coalescec(strip(&term),'[Missing term]'); %end;
    run;
    %if &common=Y %then %do;
        proc sql;
            create table _tlf_common as
            select distinct _item from
              (select s._item,s._TRTID,count(distinct s.USUBJID) as users,d.DENOM
               from _tlf_coded as s inner join _tlf_den as d on s._TRTID=d.COLID
               group by s._item,s._TRTID,d.DENOM
               having 100*calculated users>2*d.DENOM);
            create table _tlf_terms as
            select c.* from _tlf_coded as c inner join _tlf_common as t on c._item=t._item;
        quit;
        %let Bodyftnote3=Terms exceed 2% of subjects in at least one actual treatment arm before rounding. Total is not used.;
        %let Bodyftnote4=Any and class rows include qualifying terms only. Terms are screened across classes.;
        %event_cutoff_check;
    %end;
    %else %do;
        data _tlf_terms; set _tlf_coded; run;
    %end;
    data _tlf_fact;
        %fact_vars;
        set _tlf_terms;
        %if &id=T024 or &id=T025 %then %do;
            _panel=timing;
        %end;
        %else %if &id=T085 %then %do;
            _panel=ifc(missing(AEREL),'Relationship missing','Relationship NONE');
        %end;
        %else %if %length(&panel) %then %do;
            %if &panel=SEX %then %do; _panel=coalescec(_sex,'[Missing]'); %end;
            %else %if &panel=AGEGR1 %then %do; _panel=coalescec(_ageg,'[Missing]'); %end;
            %else %do; _panel=coalescec(_status,'[Missing]'); %end;
        %end;
        output;
        _item=' '; output;
        _ord=0; _section='Any qualifying record'; output;
    run;
    %let Bodyftnote2=Subjects are counted once per row. Continued headings repeat counts. Do not add rows across terms.;
    %grouped_counts(panel=&panel,paired=&paired);
%mend;

/* Numeric observations have an analysis unit (event or subject) and a separate availability flag. */
%macro event_numeric;
    %local nr;
    %guard(Preparing &id measurements);
    %nobs(_tlf_metric,nr);
    %if not &_ok %then %do; %fatal(%superq(_reason)); %end;
    %if &nr=0 %then %do; %Finish_Table; %return; %end;
    data _tlf_numeric;
        set _tlf_metric;
        COLID=_TRTID; output; COLID=&_NCOL; output;
    run;
    proc means data=_tlf_numeric nway noprint vardef=df qntldef=5;
        class measure COLID;
        var result;
        output out=_tlf_stats(drop=_TYPE_) n=n nmiss=nm mean=avg std=sd
            median=med q1=p25 q3=p75 min=lo max=hi;
    run;
    proc sql;
        create table qc.&id.stats as
        select k.measure,k.ord,d.COLID,coalesce(s.n,0) as n,coalesce(s.nm,0) as nm,
               coalesce(a.absent,0) as absent,s.avg,s.sd,s.med,s.p25,s.p75,s.lo,s.hi
        from (select distinct measure,ord from _tlf_metric) as k cross join _tlf_den as d
        left join _tlf_stats as s on s.measure=k.measure and s.COLID=d.COLID
        left join (select measure,COLID,sum(unavailable) as absent from _tlf_numeric group by measure,COLID) as a
          on a.measure=k.measure and a.COLID=d.COLID
        order by k.ord,k.measure,d.COLID;
    quit;
    data _tlf_cells;
        length TXTVar $1000 STATTYPE $12 VALUE $60;
        set qc.&id.stats;
        by ord measure;
        if first.measure then SOCN+1;
        STATTYPE='CONT'; RTYPE=1; ROWNUM=0; TXTVar=measure; VALUE=' '; output;
        RTYPE=2;
        ROWNUM=1; TXTVar='  Nonmissing'; VALUE=strip(put(n,best12.)); output;
        ROWNUM=2; TXTVar='  Missing value'; VALUE=strip(put(nm-absent,best12.)); output;
        %if &domain=ADEX %then %do;
            ROWNUM=3; TXTVar='  No parameter record'; VALUE=strip(put(absent,best12.)); output;
        %end;
        ROWNUM=4; TXTVar='  Mean (SD)'; VALUE='NE';
        if n>0 then do;
            if n=1 then VALUE=strip(put(avg,12.1))||' (NE)';
            else VALUE=catx(' ',put(avg,12.1),cats('(',put(sd,12.2),')'));
        end;
        output;
        ROWNUM=5; TXTVar='  Median'; VALUE='NE'; if n then VALUE=strip(put(med,12.1)); output;
        ROWNUM=6; TXTVar='  Q1, Q3'; VALUE='NE'; if n then VALUE=catx(', ',put(p25,12.1),put(p75,12.1)); output;
        ROWNUM=7; TXTVar='  Min, Max'; VALUE='NE'; if n then VALUE=catx(', ',put(lo,12.1),put(hi,12.1)); output;
        keep SOCN ROWNUM RTYPE TXTVar COLID STATTYPE VALUE;
    run;
    %let SpanLabel=Summary statistics;
    %let Bodyftnote4=Statistics exclude missing values. SD is the sample standard deviation. NE = Not estimable.;
    %event_numeric_checks;
    %Finish_Table;
%mend;
