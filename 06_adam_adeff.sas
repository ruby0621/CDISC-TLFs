proc printto log="C:\Users\法睧\OneDrive\\Resume\Linkedin 盡\CDISC\Log\06_adam_adeff" new;
run;
%include;

/*******************************************************************************
* Program Name : 06_adam_adeff.sas
* Purpose      : ADEEF
* Author       : Chun-Ju (Ruby) Yang
* Date         : 2026-12-30
* Input        : ADaM.ADSL, SDTM.XP
* Output       : ADaM.ADEFF
*******************************************************************************/

libname SDTM "C:\Users\法睧\OneDrive\\Resume\Linkedin 盡\CDISC\SDTM";
libname ADAM "C:\Users\法睧\OneDrive\\Resume\Linkedin 盡\CDISC\ADaM";


%let file=C:\Users\法睧\OneDrive\\Resume\Linkedin 盡\CDISC\ADAM_variables.xlsx;
%let sheet=VARIABLE_METADATA;
%let datatype=xlsx;


/*ADAM: empty dataset*/
%macro make_empty_dataset(dataset);

    proc import datafile="&file" out=_temp dbms=&datatype replace;
    sheet="&sheet";
    run;

    proc sort data=_temp;
	where domain = "&dataset";
    by varnum;	  
    run;

    %global &dataset.allvariables;/*list of variables*/
    data _null_;
    set _temp nobs=nobs end=eof;/*nobs: number of variables; eof: last row -> eof=1*/

     if _n_=1 then
        call symput("vars", compress(put(nobs,3.)));
        call symputx('var'    || compress(put(_n_, 3.)), variable);
        call symputx('label'  || compress(put(_n_, 3.)), label);
        call symputx('length' || compress(put(_n_, 3.)), put(length, 3.));

        if upcase(type) in ("INTEGER", "FLOAT") then call symputx('type' || compress(put(_n_, 3.)), "");
        else if upcase(type) in ("TEXT", "DATE", "DATETIME", "TIME") then call symputx('type' || compress(put(_n_, 3.)), "$");
        else put "ERR" "OR: not using a valid ODM type.  " type=;

        length allvariables $ 32767;	 
        retain allvariables;		
        allvariables = compress(allvariables) || "|" || left(variable); 
        if eof then call symputx(upcase(compress("&dataset" || 'ALLVARIABLES')),  left(trim(translate(allvariables," ","|"))));
    run;
     
    data EMPTY_&dataset;
        %do i=1 %to &vars;           
           attrib &&var&i label="&&label&i"  %if "&&length&i" ne "" %then length=&&type&i.&&length&i... ;
           ;
           %if &&type&i=$ %then retain &&var&i '';
           %else retain &&var&i .;
           ;
        %end;
        if 0;
    run;

%mend make_empty_dataset;

/********************************************************ADaM: ADEFF**************************************************************************************/
%make_empty_dataset(ADEFF);

data adsl;
set adam.adsl;
run;

data xp;
set sdtm.xp;
run;

proc transpose data=work.xp out=xp_trans (drop= _:);
by USUBJID;
var XPSTRESN;
id VISIT;
idlabel VISIT;
run;

data xp_trans_1;
set xp_trans;
CHG_3=Month_3-Baseline;
CHG_6=Month_6-Baseline;
run;


proc sql;
create table adeff_1 as 
select a.STUDYID, a.USUBJID, a.SITEID, a.COUNTRY,
a.RANDDT format=date9.,
a.AGE, a.AGEGR1N, a.AGEGR1, a.SEX, a.RACE, 
a.TRT01PN as TRTPN,
a.TRT01P as TRTP,
b.XPTESTCD as PARAMCD, 
b.XPTEST as PARAM,
b.VISIT as AVISIT, 
	case
		when b.VISIT="Baseline" then 0
		when b.VISIT="Month 3" then 3
		when b.VISIT="Month 6" then 6
		else .
	end as AVISITN,
b.XPBLFL as ABLFL, b.XPSEQ as XPSEQ, 
b.VISITNUM as VISITNUM,
input(b.XPDTC, yymmdd10.) as ADT format=date9.,
b.XPDY as ADY,
	case
		when b.VISIT in ("Month 3", "Month 6") then b.XPSTRESN
	end as AVAL,

	case
		when b.VISIT in ("Month 3", "Month 6") then b.XPSTRESC
	end as AVALC, 

	case
		when b.VISIT = "Baseline"  then b.XPSTRESN
	end as BASE, 

	case
		when b.VISIT="Month 3" then c.CHG_3
		when b.VISIT="Month 6" then c.CHG_6
	end as CHG,

	case
		when ^missing(calculated CHG) and calculated CHG <= -2 then "Y"
		when ^missing(calculated CHG) and calculated CHG > -2  then "N"
		else ""
	end as CRIT1FL,

 "Pain improvement from baseline of at least 2 points" as CRIT1,

	case 
		when ^missing(a.RANDDT) then 'Y'
		else 'N'
	end as ITTFL

from work.adsl as a right join work.xp as b on a.USUBJID=b.USUBJID
left join work.xp_trans_1 as c on b.USUBJID=c.USUBJID
order by USUBJID, XPSEQ;
quit;

data adam.adeff (keep= &ADEFFallvariables);
set work.empty_adeff adeff_1;
run;

;
proc printto log=unclear;
run;
