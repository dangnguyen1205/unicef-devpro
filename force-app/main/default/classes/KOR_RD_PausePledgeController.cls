public with sharing class KOR_RD_PausePledgeController {

    @AuraEnabled
    public static Map<Id, PauseData> doPausePledge(Id recordId, Date pauseStartDate, Date pauseEndDate, String pauseReason, Boolean isPause){
        Map<Id, PauseData> result = new Map<Id, PauseData>();

        try {
            
            if(!isPause) {
                pauseStartDate = null;
                pauseEndDate   = null;
                pauseReason    = null;
            }

            Map<Id, Object> mapPauseRequest = new Map<Id, Object>();
            mapPauseRequest.put(recordId, generatePauseData(pauseStartDate, pauseEndDate, null, !isPause));
            
            result = callPauseAPI(mapPauseRequest);

            system.debug('doPausePledge result : ' + result);
            
            if(result.get(recordId).isSuccess) {
                doUpdatePledge(recordId, pauseStartDate, pauseEndDate, pauseReason, isPause);
            }
            else {
                throw new KOR_CustomException('Failed to Pause Recurring Donation.');
            }
        }
        catch (Exception e) {
            system.debug(e.getStackTraceString());
            throw new KOR_CustomException(e.getMessage());
        }
        return result;
    }
    
    public static Object generatePauseData(Date startDate, Date endDate, String pauseReason, Boolean isUnpause){
        
        system.debug('pauseReason in generatePauseData : ' + pauseReason);
        system.debug('isUnpause : ' + isUnpause);

        if(!isUnpause) {
            Integer betweenMonth = startDate.monthsBetween(endDate);
            if(betweenMonth > 12) {
                Date tempEndDate = startDate.addMonths(11);
                endDate = Date.newInstance(tempEndDate.year(), tempEndDate.month(), endDate.day());
            }
        }
        
        Object pauseWrapper  = new PauseData(startDate, endDate, pauseReason, isUnpause);
        String JSONPauseData = JSON.serialize(pauseWrapper);
        Object rdPauseData   = (Map<String, Object>) JSON.deserializeUntyped(JSONPauseData);

        return rdPauseData;
    }

    public static Map<Id, PauseData> callPauseAPI(Map<Id, Object> mapPauseRequest) {
        Map<String, Object> params  = new Map<String, Object> { 'PauseData' => mapPauseRequest };
        npsp.Callable_API   apiPause = new npsp.Callable_API();
        String jsonResponse = String.valueOf(apiPause.call('rd2.pause', params));

        return (Map<Id, PauseData>) JSON.deserialize(jsonResponse, Map<Id, PauseData>.class);
    }

    private static void doUpdatePledge(Id recordId, Date pauseStartDate, Date pauseEndDate, String pauseReason, Boolean isPause) {
        npe03__Recurring_Donation__c objRD = new npe03__Recurring_Donation__c();
        objRD.Id = recordId;
        objRD.KOR_Pause_Start_Date__c = pauseStartDate;
        objRD.KOR_Pause_End_Date__c   = pauseEndDate;
        objRD.KOR_Pause_Reason__c     = pauseReason;
        objRD.KOR_Is_Pause__c         = isPause;
        update objRD;
    }

    // public static void doInstallmentUpdate(st<npe03__Recurring_Donation__c> targets) {
        
    //     Id     recordId;
    //     Date   pauseStartDate;
    //     Date   pauseEndDate; 
    //     String pauseReason;
    //     Map<Id, Object> mapPauseRequest = new Map<Id, Object>();

    //     for(npe03__Recurring_Donation__c objRD : targets) {
    //         pauseStartDate = objRD.npe03__Next_Payment_Date__c;
    //         pauseEndDate   = objRD.KOR_Pause_End_Date__c;
    //         pauseReason    = objRD.KOR_Pause_Reason__c;

    //         mapPauseRequest.put(objRD.Id, generatePauseData(pauseStartDate, pauseEndDate, pauseReason));
    //     }

    //     if(mapPauseRequest.size() > 0) {
 
    //         Map<String, Object> params  = new Map<String, Object> { 'PauseData' => mapPauseRequest };
    //         npsp.Callable_API   apiTest = new npsp.Callable_API();
    //         String jsonResponse = String.valueOf(apiTest.call('rd2.pause', params));
    //     }
    // }



    // 정기 기부 일시 중지 API 호출
    // private static Map<Id, PauseData> doInstallmentUpdate(Id recurringDonationId, Date startDate, Date endDate, String pauseReason){
    //     Map<Id, PauseData> result = new Map<Id, PauseData>();
    //     // startDate, endDate를 스케줄 관리 (12개 레코드) 범위에 맞게 조정
    //     Map<Id, Object> rdPauseData = new Map<Id, Object>{
    //         recurringDonationId => new PauseData(startDate, endDate, pauseReason, false)
    //     };

    //     try {
    //         // Convert Pause Data to Maps
    //         for (Id key : rdPauseData.keySet()) {
    //             String JSONPauseData = JSON.serialize(rdPauseData.get(key));
    //             rdPauseData.put(key, (Map<String, Object>)JSON.deserializeUntyped(JSONPauseData));
    //         }
            
    //         Map<String, Object> params = new Map<String, Object> { 'PauseData' => rdPauseData };
            
    //         npsp.Callable_API apiTest = new npsp.Callable_API();
            
    //         String jsonResponse = String.valueOf(apiTest.call('rd2.pause', params));

    //         result = (Map<Id, PauseData>)JSON.deserialize(jsonResponse, Map<Id, PauseData>.class);

    //         system.debug('result : ' + result);

    //     } catch(Exception ex) {
    //         System.debug('- Error Caught ' + ex.getMessage());
    //     }
    //     return result;
    // }
    

    public static npe03__Recurring_Donation__c getPledge(Id recordId) {
        List<npe03__Recurring_Donation__c> results = new List<npe03__Recurring_Donation__c>();
        results = [
            SELECT Id
                 , npe03__Next_Payment_Date__c
                 , KOR_Pause_Start_Date__c
                 , KOR_Pause_End_Date__c
                 , KOR_Pause_Reason__c
                 , npsp__Day_of_Month__c
            FROM   npe03__Recurring_Donation__c
            WHERE  Id = :recordId
        ];
        return results[0];
    }

    private class PauseData {
        // Request
        public Date startDate;
        public Date EndDate;
        public String statusReason;
        public Boolean unPause;
        // Request Result
        public Boolean isSuccess;
        public String error;
        
        // Constructor to define required values to pass to the api.
        public PauseData(Date startDate, Date endDate, String reason, Boolean unPause) {
            this.startDate    = startDate;
            this.endDate      = endDate;
            this.statusReason = reason;
            this.unPause      = unPause;
        }
        
    }

    private class InstallmentWrapper {
        public Id scheduleId;
        public Id recurringDonationId;
        public String paymentMethod;
        public Decimal installmentAmount;
        public String currencyCode;
        public Date closeDate;
        public Id campaignId;
    }
}