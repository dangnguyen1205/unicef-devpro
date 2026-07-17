public with sharing class KOR_GetSttFlowAction {
	public class Request {
        @InvocableVariable(required=true)
        public Id caseId;  // Flow will pass the Case record Id
    }
    
    // This inner class defines what data Apex can return back to Flow
    public class Response {
        @InvocableVariable
        public Boolean result;
        @InvocableVariable
        public String content;
        @InvocableVariable
        public String contentSummary;
        @InvocableVariable
        public String sttStatus;
    }

    @InvocableMethod(
        label='Get STT From Flow' 
        description=''
    )
    public static List<Response> getSTT(List<Request> requests) {
        List<Response> results = new List<Response>();
		Set<Id> caseIds = new Set<Id>();
        for (Request req : requests) {
            caseIds.add(req.caseId);
        }
        
        for (Case rec : [SELECT Id, sescore__Type__c, KOR_Call_ID__c, KOR_STT_Status__c FROM Case WHERE Id IN :caseIds]) {
            results.add(getSTT(rec));
        }

        return results;
    }
    
    public static Response getSTT(Case rec) {
        Response resRec = new Response();
        resRec.result = false;
        
        if (rec.KOR_STT_Status__c ==  'Waiting' ) {
            resRec.sttStatus = 'Failed round 1';
        } else if (rec.KOR_STT_Status__c ==  'Failed round 1' ) {
            resRec.sttStatus = 'Failed round 2';
        } else if (rec.KOR_STT_Status__c ==  'Failed round 2' ) {
            resRec.sttStatus = 'Failed round 3';
        }
        
        // JSON body
        String jsonBody = JSON.serialize(new Map<String, String>{
            'projCd' => rec.sescore__Type__c,
            'uid' => rec.KOR_Call_ID__c
		});
        
        try {
            HttpResponse res = new KOR_IF_UTIL('IF_CTI_006').webCallout(null, null, jsonBody, null, 10000, true);
            if (res.getStatusCode() == 200) {
                Map<String, Object> resMap = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
                if (resMap.containsKey('code')) {
                    if (resMap.get('code') == 'OK') {
                        resRec.result = true;
                        resRec.sttStatus ='Success';
                        if (resMap.containsKey('data')) {
                            List<Object> dataList = (List<Object>) resMap.get('data');
                            Map<String, Object> firstItem = (Map<String, Object>) dataList[0];                
                            resRec.content = (String) firstItem.get('content');
                            resRec.contentSummary = (String) firstItem.get('contentSummary');
                        }
                    }
                }
            }
        } catch (Exception ex) {
            System.debug(ex.getMessage());
        }
        
        return resRec;
    }
}