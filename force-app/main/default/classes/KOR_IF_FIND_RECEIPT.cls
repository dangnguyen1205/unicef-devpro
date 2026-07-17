@RestResource(urlMapping='/UNICEF/find-receipt')
global without sharing class KOR_IF_FIND_RECEIPT {
    
    @HttpPost
    global static void doPost() {
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        res.addHeader('Content-Type', 'application/json; charset=UTF-8');
        
        // 파라미터 수신
        String sponsorCode  = req.params.get('donor_id');
        String requestType  = req.params.get('request_type'); // EMAIL, FAX, POST
        String resumeYyyy   = req.params.get('yyyy');  // ex: 2024
        String faxPhone   = req.params.get('fax_phone');
        
        
        Map<String,Object> response = new Map<String,Object>();
        
        try {
            List<Contact> contactRec = [SELECT Id, KOR_Mailing_Address__c, KOR_Mailing_Address_Detail__c, KOR_Mailing_Zip_Code__c, Email, Fax FROM Contact WHERE sescore__Supporter_Id__c = :sponsorCode];
            
            if (contactRec.isEmpty()) {
                throw new CustomException('Donor is not existed');
            }
            
            // 날짜 범위 세팅
            Date startDate = Date.valueOf(resumeYyyy + '-01-01');
            Date endDate   = Date.valueOf(resumeYyyy + '-12-31');
            
            KOR_Certificate_Issuerance_History__c cert = new KOR_Certificate_Issuerance_History__c(
                KOR_Certificate_Type__c = 'PA',
                KOR_Request_Interval__c = 'Year',
                KOR_Is_Address_Display__c = true,
                KOR_Is_Resident_Display__c = true,
                KOR_Start_Date__c = startDate,
                KOR_End_Date__c   = endDate,
                KOR_Contact__c = contactRec[0].Id
            );
            
            // 발송 방법별 조건 처리
            if(requestType == 'E'){
                cert.KOR_Email__c = contactRec[0].Email;
                cert.KOR_Email_Status__c = 'Waiting';
                cert.KOR_Request_Email__c = true;
            }
            else if(requestType == 'F'){
                if (String.isBlank(faxPhone)) {
                    cert.KOR_Fax__c = contactRec[0].Fax;
                } else {
                    cert.KOR_Fax__c = faxPhone;
                }
                cert.KOR_Fax_Status__c = 'Waiting';
                cert.KOR_Request_Fax__c = true;
            }
            else if(requestType == 'P'){
                cert.KOR_Mailing_Address__c = contactRec[0].KOR_Mailing_Address__c;
                cert.KOR_Mailing_Address_Detail__c = contactRec[0].KOR_Mailing_Address_Detail__c;
                cert.KOR_Mailing_Zip_Code__c = contactRec[0].KOR_Mailing_Zip_Code__c;
                cert.KOR_DM_Status__c = 'Waiting';
                cert.KOR_Request_DM__c = true;
            }
            
            insert cert;
            
            response.put('result_code', '0000');
            
        } catch(Exception e) {
            response.put('result_code', '0099');
            response.put('message', 'Error: ' + e.getMessage());
        }
        
        res.responseBody = Blob.valueOf(JSON.serialize(response));
    }
}