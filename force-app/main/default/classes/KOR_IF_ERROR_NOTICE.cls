/**
 * @description       : 중계서버 알림 메일 발송
 * @author            : jamespark@daeucna.com
 * @group             : 
 * @last modified on  : 2025-08-22
 * @last modified by  : jamespark@daeucna.com
 * Modifications Log 
 * Ver   Date         Author                  Modification
 * 1.0   2025-08-22   jamespark@daeucna.com   Initial Version
**/

@RestResource(urlMapping='/UNICEF/interface/errorNotice')
global without sharing class KOR_IF_ERROR_NOTICE {
    @HttpPost
    global static void doPost() {
        RestRequest req = RestContext.request;
        String reqeustBody = req.requestBody.toString();
        System.debug('reqeustBody : ' + reqeustBody);

        Map<String, Object> jsonMap = (Map<String, Object>) JSON.deserializeUntyped(reqeustBody);

        System.debug('jsonMap : ' + jsonMap);

        String subject  = String.valueOf(jsonMap.get('subject'));
        String contents = String.valueOf(jsonMap.get('contents'));
        String receiver = String.valueOf(jsonMap.get('receiver'));
        OrgWideEmailAddress[] owea = [SELECT Id FROM  OrgWideEmailAddress WHERE Address ='udonorcare@gmail.com'];
        try {
            // 메일 발송 로직
            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            List<String> receiverList = receiver.split(',');
            mail.setToAddresses(receiverList);
            mail.setSubject(subject);
            mail.setBccSender(false);
            mail.setUseSignature(false);
            mail.setPlainTextBody(contents);
            mail.setSenderDisplayName('중계서버 관리자');

            //mail.setOrgWideEmailAddressId(owea.get(0).Id);

            Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });
        } catch (Exception e) {
            System.debug(e.getMessage());
        }

        RestContext.response.statusCode = 200; // Set HTTP status code (e.g., Created)
        RestContext.response.addHeader('Content-Type', 'application/json'); // Set Content-Type header
        RestContext.response.responseBody = Blob.valueOf('{"result": "success"}');
    }
}