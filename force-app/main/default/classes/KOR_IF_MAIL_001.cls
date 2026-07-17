public with sharing class KOR_IF_MAIL_001 {
    
    public class Input {
        public String USER_ID;
        public String TITLE;
        public String CONTENT;
        public String SENDER;
        public String SENDER_ALIAS;
        public String RECEIVER_ALIAS;
        public String FILE_NAME;
        public String VERSIONDATA_URL;
        public String CRM_ID;
        public String FILE_PASSWORD;

        public Input() {
            USER_ID = 'unicef';
            SENDER  = 'sdnam@unicef.or.kr';
            SENDER_ALIAS = 'sdnam@unicef.or.kr';
            RECEIVER_ALIAS = 'je.lee@daeunextier.com';
        }
    }
    
    public class Output {
        public String MAIL_ID;
        public String REAL_ID;
    }


    public void execute(Input objInput) {
        KOR_IF_UTIL ifUtil = new KOR_IF_UTIL('IF_MY_MAILER_SEND_REQ');
        Map<String, String> headers;
        Map<String, String> parameters;
        String requestBody;
        Boolean isLogged;
        Integer timeout;

        objInput = new Input();

        objInput.TITLE     = 'Certificate Send Test';
        objInput.CONTENT   = '메일 본문 테스트입니다.';
        objInput.FILE_NAME = 'PA_0001_01.pdf';
        objInput.CRM_ID    = 'a1YJO000000HVSP2A4';
        objInput.VERSIONDATA_URL = 'https://unicefkr--devpro.sandbox.my.salesforce.com/services/data/v63.0/sobjects/ContentVersion/068JO0000010J25YAE/VersionData';
        objInput.FILE_PASSWORD   = '921122';
        HttpResponse response = ifUtil.webCallout(null, null, JSON.serialize(objInput), null, true);

        Output objOutput = new Output();
        objOutput = (Output)JSON.deserialize(response.getBody(), Output.class); 

        system.debug('objOutput : ' + objOutput);
    }
 }