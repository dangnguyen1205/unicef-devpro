global without sharing class KOR_RD_PauseStatusCheck_ba implements Database.Batchable<SObject>, Database.Stateful{
    
    global KOR_RD_PauseStatusCheck_ba(){}

	global database.querylocator start(Database.BatchableContext BC){

        Date checkDate = system.today();
        String status = 'Active';

        String strQuery = '';
        strQuery += 'SELECT Id, npsp__Status__c';
        strQuery += 'FROM   npe03__Recurring_Donation__c';
        strQuery += 'WHERE  (npsp__Status__c = \'Pause\' and KOR_Pause_End_Date__c = :checkDate)';
        strQuery += 'OR     (npsp__Status__c = \'Active\' and KOR_Pause_Start_Date__c <= :checkDate)';

		return Database.getQueryLocator(strQuery);
	}
	
	global void execute(Database.BatchableContext BC, List<npe03__Recurring_Donation__c> scope){
        
        Date checkDate = system.today();

        for(npe03__Recurring_Donation__c objRD : scope) {
            //scope.npsp__Status__c ='Active';
            switch on objRD.npsp__Status__c {
                when 'Pause' {
                    if(objRD.KOR_Pause_End_Date__c >= checkDate) {
                        objRD.npsp__Status__c ='Active';
                    }
                }
                when 'Active' {
                    if(objRD.KOR_Pause_Start_Date__c <= checkDate) {
                        objRD.npsp__Status__c ='Pause';
                    }
                }
            }
        }

        update scope;
	}
	
	global void finish(Database.BatchableContext BC){}
	
}