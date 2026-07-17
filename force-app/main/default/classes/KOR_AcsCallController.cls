public with sharing class KOR_AcsCallController {

    public class RequestItem {
        public String seq { get; set; }
        public String donorId { get; set; }
        public String giftId { get; set; }
        public String regCd { get; set; }
        public String socialSecretNo { get; set; }
        public String account { get; set; }
        public String bankName { get; set; }
        public String lastName { get; set; }
        public String mobilePhone { get; set; }
        public String cDate { get; set; }
        public String cid { get; set; }
        public String pStatus { get; set; }
        public String pDate { get; set; }
    }

    public class ResponseDto {
        @AuraEnabled public String totalCnt { get; set; }
        @AuraEnabled public String successCnt { get; set; }
        @AuraEnabled public String failCnt { get; set; }
        @AuraEnabled public List<FailItem> failList { get; set; }
    }

    public class FailItem {
        public String donorId { get; set; }
        public String message { get; set; }
    }

    @AuraEnabled
    public static void sendAcsCall(String recordId) {
        try {

            List<String> mandateIds = new List<String>();
            mandateIds.add(recordId);

            List<sescore__Mandate__c> mandates = [
                SELECT Id,
                       KOR_Mandate_Id__c,
                       KOR_Resident_Registration_Number__c,
                       KOR_Account_Card_Number__c,
                       KOR_Bank_Card_Name__c,
                       sescore__Contact__r.LastName,
                       sescore__Contact__r.MobilePhone,
                       sescore__Contact__r.sescore__Supporter_Id__c
                FROM sescore__Mandate__c
                WHERE Id IN :mandateIds
            ];

            List<RequestItem> items = new List<RequestItem>();
            Integer seqNo = 1;
            for (sescore__Mandate__c m : mandates) {
                RequestItem item = new RequestItem();
                item.seq = String.valueOf(seqNo++);
                item.donorId = m.sescore__Contact__r.sescore__Supporter_Id__c;
                item.giftId = m.KOR_Mandate_Id__c;
                item.regCd = 'FT00';
                item.socialSecretNo = m.KOR_Resident_Registration_Number__c;
                item.account = m.KOR_Account_Card_Number__c;
                item.bankName = m.KOR_Bank_Card_Name__c;
                item.lastName = m.sescore__Contact__r.LastName;
                item.mobilePhone = m.sescore__Contact__r.MobilePhone;
                item.cDate = System.now().format('yyyyMMdd'); // yyyymmdd
                item.cid = '027238215'; // fixed number
                item.pStatus = 'INI';
                item.pDate = System.now().format('yyyy-MM-dd HH:mm:00');
                items.add(item);
            }

            String jsonBody = JSON.serialize(new Map<String, Object>{
                'list' => items,
                'totalCnt' => items.size()
            });
            
        	HttpResponse res = new KOR_IF_UTIL('IF_CTI_004').webCallout(null, null, jsonBody, null, 10000, true);

            if (res.getStatusCode() == 200) {
                ResponseDto responseDto = (ResponseDto) JSON.deserialize(res.getBody(), ResponseDto.class);

                if (responseDto.failList != null && !responseDto.failList.isEmpty()) {
                    List<String> failList = new List<String>();
                    for (FailItem failItem : responseDto.failList) {
                        failList.add(failItem.donorId + ': ' + failItem.message);
                    }
                    throw new CustomException(String.join(failList, '\r\n'));
                }
            }


        } catch (Exception e) {
            throw new CustomException(e.getMessage());
        }
    }
}