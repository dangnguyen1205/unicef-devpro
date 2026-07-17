/************************************************************************************
 * File Name   		:
 * Author	  		: sj.Kang
 * Date				: 2025-08-27
 * Tester	  		:
 * Description 		:
 * Modification Log
 * ===================================================================================
 * Ver      Date            Author          Modification
 * ===================================================================================
 *  1.0      2025-08-27        sj.Kang            Create
 * **********************************************************************************/
global class KOR_IF_FIT_NAVER_ba implements Database.Batchable<SObject>, Database.AllowsCallouts, Database.Stateful {

    public KOR_IF_FIT_NAVER_ba (Date paramOrgDate, Date paramTargetDate, String paramReRequest, Datetime pDtmWork){

    }

    global Database.QueryLocator start(Database.BatchableContext bc) {
        String strQuery ='';

        strQuery = '';

        return Database.getQueryLocator(strQuery);
    }

    global void execute(Database.BatchableContext bc, List<npe01__OppPayment__c> listDonation) {

    }

    global void finish(Database.BatchableContext bc) {

    }
}