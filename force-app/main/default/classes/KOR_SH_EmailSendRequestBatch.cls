public with sharing class KOR_SH_EmailSendRequestBatch implements Database.Batchable<sObject>, Database.AllowsCallouts {
    private Set<Id> setTargetIds = new Set<Id>();
    private Set<Id> setSendResultIds = new Set<Id>();

    public KOR_SH_EmailSendRequestBatch(Set<Id> setTargetIds) {
        this.setTargetIds = setTargetIds;
    }

    public Database.QueryLocator start(Database.BatchableContext bc) {        
        return Database.getQueryLocator([
                SELECT Id
                     , KOR_Send_Channel__c
                     , KOR_Certificate_Issuerance_History__c
                     , KOR_Certificate_Issuerance_History__r.KOR_Certificate_File_Url__c
                FROM   KOR_Send_History__c
                WHERE  Id IN: setTargetIds
        ]);
    }
    
    public void execute(Database.BatchableContext BC, List<KOR_Send_History__c> scope){ 
        KOR_Send_History__c currentSendHistory = KOR_UTIL_SendRequest.getSendHistory(scope[0].Id);

        String responseBody = KOR_UTIL_SendRequest.doSendRequest(currentSendHistory);
        KOR_UTIL_SendRequest.EmailSendRequestOutput output = new KOR_UTIL_SendRequest.EmailSendRequestOutput();

        if(String.isNotBlank(responseBody)) {
            output = (KOR_UTIL_SendRequest.EmailSendRequestOutput) JSON.deserialize(responseBody, KOR_UTIL_SendRequest.EmailSendRequestOutput.class);
        }
        else {
            output.result = 'fail';
        }
        
        if(output.result == 'fail') {
            currentSendHistory.KOR_Send_Status__c = output.result;
        }
        currentSendHistory.KOR_Send_Date_Time__c = DateTime.now();
        update currentSendHistory;
        
        setSendResultIds.add(currentSendHistory.Id);

    }

    private KOR_Send_History__c getSendHistory(Id sendHistoryId) {
        return [
                SELECT Id
                    , KOR_Email__c
                    , KOR_Send_Status__c
                    , KOR_Certificate_Issuerance_History__c
                    , KOR_Certificate_Issuerance_History__r.KOR_Certificate_File_Url__c
                FROM   KOR_Send_History__c
                WHERE  Id =: sendHistoryId
        ][0];
    }

    public void finish(Database.BatchableContext BC){
        // 발송결과 조회

    }
    
}