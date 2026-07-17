// TODO : 각종 인증 정보 관리 변경(하드코딩 -> 메타데이터)
public without sharing class KOR_UTIL_SendRequest {
    public static Map<String, String> getMapContactInfoKey(String sObjectName){
        Map<String, String>  mapContactInfo = new Map<String, String>();

        switch on sObjectName {
            when 'Contact' {
                mapContactInfo.put('contactId',     'Id');
                mapContactInfo.put('contactName',   'Name');
                mapContactInfo.put('contactMobile', 'MobilePhone');
                mapContactInfo.put('contactMobile', 'MobilePhone');
            }
            when 'Case' {
                mapContactInfo.put('contactId',    'ContactId');
                mapContactInfo.put('contactName',   'Contact.Name');
                mapContactInfo.put('contactMobile', 'Contact.MobilePhone');
                mapContactInfo.put('contactMobile', 'MobilePhone');
            }
            when 'Opportunity' {
                mapContactInfo.put('contactId',     'npsp__Primary_Contact__c');
                mapContactInfo.put('contactName',   'npsp__Primary_Contact__r.Name');
                mapContactInfo.put('contactMobile', 'npsp__Primary_Contact__r.MobilePhone');
                mapContactInfo.put('contactMobile', 'MobilePhone');
            }
            when 'npe03__Recurring_Donation__c' {
                mapContactInfo.put('contactId',    'npe03__Contact__c');
                mapContactInfo.put('contactName',  'npe03__Contact__r.Name');
                mapContactInfo.put('contactEmail', 'npe03__Contact__r.MobilePhone');
                mapContactInfo.put('contactMobile', 'MobilePhone');
            }
            
            when 'KOR_Temp_Pledge__c' {
                mapContactInfo.put('contactId',     'Id');
                mapContactInfo.put('contactName',   'KOR_Donor_Name__c');
                mapContactInfo.put('contactMobile', 'KOR_Mobile_Phone__c');
            }
        }
        return mapContactInfo;
    }

    /*
    String sObjType = 'Opportunity';
    String templateCode = 'bizp_2025051417341244482640174';
    List<Id> listTargetIds = new List<Id>{'006JO00000C2h8QYAR'};
    KOR_UTIL_SendRequest.doSendAlimtalkBulk(sObjType, templateCode, listTargetIds);
    */ 
    public static void doSendAlimtalkBulk(String sObjType, String templateCode, List<Id> listTargetIds) {
        // List<KOR_SendHistory__c> listInsertSendHistory = new List<KOR_SendHistory__c>();
        
        Map<String, String> mapContactInfo = getMapContactInfoKey(sObjType);

        WrapperSend item = new WrapperSend();
        WrapperAlimtalk wrapper = new WrapperAlimtalk();
        List<Object> if_list = new List<Object>();


        KOR_Template__c template = getTemplate(templateCode);
        List<KOR_Template_Variable__c> listTemplateVariable = getTemplateVariableList(templateCode);

        Set<String> setFields = new Set<String>();
        setFields.addAll(mapContactInfo.values());

        for(KOR_Template_Variable__c tplVal : listTemplateVariable) {
            if(tplVal.KOR_Variable_Type__c == 'Field') {
                if(!tplVal.KOR_Is_Lookup__c) {
                    setFields.add(tplVal.KOR_Field_Api__c);
                }
                else {
                    setFields.add(tplVal.KOR_Lookup_SObject__c + '.' + tplVal.KOR_Lookup_Field__c);
                }
            }
        }

        Map<Id, SObject> mapTargetRecord = new Map<Id, SObject>(); 
        String strQuery = 'SELECT ' + String.join(setFields, ', ') + ' FROM ' + sObjType + ' WHERE Id IN :listTargetIds';
        mapTargetRecord.putAll(Database.query('SELECT ' + String.join(setFields, ', ') + ' FROM ' + sObjType + ' WHERE Id IN :listTargetIds'));        
        
        Integer seq = 1;
        String  sendHistoryKey;
        String  extraContent = System.JSON.serialize(getMessageContent(templateCode));

        SObject  objTarget = null;
        String  messageBody = template.KOR_Template_Content__c;
        SObject childObject = null;

        List<String> listContactName = mapContactInfo.get('contactName').split('\\.');
        List<String> listContactMobile = mapContactInfo.get('contactMobile').split('\\.');
        
        for(Id keyId : mapTargetRecord.keySet()) {  
            
            messageBody = template.KOR_Template_Content__c;
            objTarget = mapTargetRecord.get(keyId);
            sendHistoryKey = getSendHistoryKey(String.valueOf(seq), template.KOR_Template_Number__c);

            for(KOR_Template_Variable__c objTplVal : listTemplateVariable) {
                // 치환 방법이 Field일 경우 처리
                if(objTplVal.KOR_Variable_Type__c == 'Field') {
                    // 치환 대상 필드가 Lookup일 경우 처리
                    if(objTplVal.KOR_Is_Lookup__c && objTarget.getSObject(objTplVal.KOR_Lookup_SObject__c) != null) {
                        childObject = (SObject) objTarget.getSObject(objTplVal.KOR_Lookup_SObject__c);
                        if(childObject != null && childObject.get(objTplVal.KOR_Lookup_Field__c) != null) {
                            messageBody = messageBody.replace(objTplVal.KOR_Variable_Api__c, String.valueOf(childObject.get(objTplVal.KOR_Lookup_Field__c)));
                        }        
                    }
                    else { // 치환 대상 필드가 Lookup이 아닌 경우 처리
                        messageBody = messageBody.replace(objTplVal.KOR_Variable_Api__c, String.valueOf(objTarget.get(objTplVal.KOR_Field_Api__c)));
                    }
                }
                // 치환 대상 변수가 직접 입력일 경우 고정 변수 기본 값으로 치환
                else if(objTplVal.KOR_Variable_Type__c == 'Manual'){
                    messageBody = messageBody.replace(objTplVal.KOR_Variable_Api__c, objTplVal.KOR_Default_Value__c);
                }
            }

            wrapper = new WrapperAlimtalk();
            wrapper.CMID          = sendHistoryKey;
            wrapper.MSG_KEY       = sendHistoryKey;
            wrapper.ATTACHED_FILE = sendHistoryKey;
            wrapper.MSG_BODY      = messageBody;  
            wrapper.TEMPLATE_CODE = templateCode;
            wrapper.RE_BODY       = messageBody; 
            wrapper.SEND_TIME     = Datetime.now().format('yyyy-MM-dd HH:mm:ss');
            wrapper.DEST_PHONE    = listContactMobile.size() == 1 ? String.valueOf(objTarget.get(listContactMobile[0])) : String.valueOf(((SObject) objTarget.getSObject(listContactMobile[0])).get(listContactMobile[1]));
            wrapper.DEST_NAME     = listContactName.size() == 1 ? String.valueOf(objTarget.get(listContactName[0])) : String.valueOf(((SObject) objTarget.getSObject(listContactName[0])).get(listContactName[1]));
            wrapper.CONTENTS      = extraContent;
            wrapper.SEQ           = String.valueOf(seq);
            if_list.add(wrapper);
            seq++;
        }

        item.IF_LIST = if_list;
        HttpResponse res = new KOR_IF_UTIL('IF_BIZ_001').webCallout(null, null, System.JSON.serialize(item), null, 10000, true);
    }

    
    public static KOR_Template__c getTemplate(String templateCode) {
        return [
            SELECT Id
                 , Name
                 , KOR_Template_Type__c
                 , KOR_Template_Code__c
                 , KOR_Template_Content__c
                 , KOR_Template_Number__c
                 , KOR_Message_Type__c
                 , KOR_Button_Name1__c
                 , KOR_Button_Name2__c
                 , KOR_Button_Name3__c
                 , KOR_Button_Name4__c
                 , KOR_Button_Type1__c
                 , KOR_Button_Type2__c
                 , KOR_Button_Type3__c
                 , KOR_Button_Type4__c
                 , KOR_Button_Link_PC1__c
                 , KOR_Button_Link_PC2__c
                 , KOR_Button_Link_PC3__c
                 , KOR_Button_Link_PC4__c
                 , KOR_Button_Link_Mobile1__c
                 , KOR_Button_Link_Mobile2__c
                 , KOR_Button_Link_Mobile3__c
                 , KOR_Button_Link_Mobile4__c
            FROM  KOR_Template__c
            WHERE KOR_Template_Code__c =: templateCode
        ];
    }

    
    public static List<KOR_Template_Variable__c> getTemplateVariableList(String templateCode) {
        return [
                SELECT Id
                     , Name
                     , KOR_Order__c
                     , KOR_Variable_Api__c
                     , KOR_Variable_Label__c
                     , KOR_Variable_Type__c
                     , KOR_SObject_Api__c
                     , KOR_Field_Api__c
                     , KOR_Lookup_SObject__c
                     , KOR_Lookup_Field__c
                     , KOR_Default_Value__c
                     , KOR_Is_Lookup__c
                     , KOR_Is_Active__c
                FROM   KOR_Template_Variable__c 
                WHERE  KOR_Template__r.KOR_Template_Code__c =: templateCode
                ORDER BY KOR_Order__c ASC
        ];
    }



    // Send Key 규칙 : {TARGET_ID}_{TEMPLATE_NUMBER}_{yyyyMMddhhmmss}
    // 단건 발송
    // 발송 주체 별 TARGET_ID 규칙
    // Contact : sescore__Supporter_Id__c
    // Gift    : KOR_Donation_Id__c
    // Pledge  : KOR_Pledge_Id__c
    // Case    : CaseNumber
    // sescore__Mandate__c : KOR_Mandate_Id__c
    public static String getSendHistoryKey(String donorId, String templateSerialNumber) {
        return donorId + '_' + templateSerialNumber + '_' + Datetime.now().format('yyyyMMddHHmmss');
    } 

    public static void doSendMessage(Id targetId, String templateCode, String templateType, String receiverName, String receiverContact, String messageTitle, String messageBody){
        // Send Hitory Key 
        DateTime sendTime = Datetime.now();
        String   donorId  = [SELECT sescore__Supporter_Id__c FROM Contact WHERE Id =: targetId][0].sescore__Supporter_Id__c;
        String   templateSerialNumber = 'Manually';
        KOR_Template__c targetTemplate;
        
        if(String.isNotBlank(templateCode)) {
            targetTemplate = KOR_MessageSendModalController.getTemplate(templateCode);
            templateSerialNumber = targetTemplate.KOR_Template_Number__c;
        }

        String sendHistoryKey = getSendHistoryKey(donorId, templateSerialNumber);
        system.debug('messageBody : ' + messageBody);

        switch on templateType {
            when 'SMS' {
                doSendMMS(templateCode, receiverName, receiverContact, sendHistoryKey, messageTitle, messageBody);
            }
            when 'Alimtalk' {
                doSendAlimtalk(templateCode, receiverName, receiverContact, sendHistoryKey, messageTitle, messageBody);
            }
            when 'Email' {
                doSendEmail(templateCode, receiverName, receiverContact, sendHistoryKey, messageTitle, messageBody);
            }
        }

        String sObjectName = targetId.getSobjectType().getDescribe().getName();

        KOR_Send_History__c newSendHistory = new KOR_Send_History__c(); 
        newSendHistory.KOR_Sender__c              = UserInfo.getUserId();
        newSendHistory.KOR_Send_Date_Time__c      = sendTime;
        newSendHistory.KOR_Mobile__c              = receiverContact;
        newSendHistory.KOR_Send_Status__c         = 'InProgress';
        newSendHistory.KOR_Send_Channel__c        = 'SMS';
        newSendHistory.KOR_Send_Transaction_Id__c = sendHistoryKey;
        newSendHistory.KOR_Message_Title__c       = messageTitle;
        newSendHistory.KOR_Message_Description__c = messageBody;
        newSendHistory.KOR_Template__c            = String.isNotBlank(templateCode) ? targetTemplate.Id : null;

        if(sObjectName == 'KOR_Temp_Pledge__c') {
            newSendHistory.KOR_Temp_Pledge__c = targetId;
        }
        else {
            newSendHistory.KOR_Contact__c = targetId;
        }
        
        insert newSendHistory;
    }

    public static void doSendEmail(String templateCode, String receiverName, String receiverContact, String sendHistoryKey, String messageTitle, String messageBody) {
        system.debug('doSendEmail access');
        List<WrapperEmail> if_list = new List<WrapperEmail>();

        WrapperEmail wrapper = new WrapperEmail();
        wrapper.CRM_ID  = sendHistoryKey.substring(0, 20);
        wrapper.TITLE   = messageTitle;
        wrapper.CONTENT = messageBody;
        wrapper.RECEIVER_ALIAS = 'sendo2107@naver.com';
        wrapper.FILE_NAME = 'PA_0001_01.pdf';
        wrapper.VERSIONDATA_URL = 'https://unicefkr--devpro.sandbox.my.salesforce.com/services/data/v63.0/sobjects/ContentVersion/068JO0000010J25YAE/VersionData';
        wrapper.FILE_PASSWORD = '921122';
        
        system.debug('wrapper : ' + wrapper);
        if_list.add(wrapper);

        WrapperSend item = new WrapperSend();
        item.IF_LIST = if_list;
        // HttpResponse res = new KOR_IF_UTIL('IF_MAIL_003').webCallout(null, null, System.JSON.serialize(item), null, 10000, true);
        HttpResponse res = new KOR_IF_UTIL('IF_MAIL_003').webCallout(null, null, System.JSON.serialize(wrapper), null, 10000, true);
    }


    public static void doSendMMS(String templateCode, String receiverName, String receiverContact, String sendHistoryKey, String messageTitle, String messageBody) {
        
        List<WrapperMMS> if_list = new List<WrapperMMS>();
        WrapperMMS wrapper = new WrapperMMS();
        wrapper.SEND_DATE     = Datetime.now().format('yyyyMMddHHmmss');
        wrapper.DEST_INFO     = receiverName + '^' + receiverContact.replaceAll('-', '');
        wrapper.SUBJECT       = messageTitle;
        wrapper.MMS_MSG       = messageBody;
        wrapper.RESERVED9     = sendHistoryKey;
        if_list.add(wrapper);

        WrapperSend item = new WrapperSend();
        item.IF_LIST = if_list;
        HttpResponse res = new KOR_IF_UTIL('IF_KT_001').webCallout(null, null, System.JSON.serialize(item), null, 10000, true);
        
    }
    
    public static void doSendAlimtalk(String templateCode, String receiverName, String receiverContact, String sendHistoryKey, String messageTitle, String messageBody){
        
        List<Object> if_list = new List<Object>();
        WrapperAlimtalk wrapper = new WrapperAlimtalk();
        SYSTEM.DEBUG('SEND HISTORY KEY : ' + sendHistoryKey);
      
        wrapper.CMID          = sendHistoryKey;
        wrapper.MSG_KEY       = sendHistoryKey;
        wrapper.ATTACHED_FILE = sendHistoryKey;
        wrapper.SEND_TIME     = Datetime.now().format('yyyy-MM-dd HH:mm:ss');
        wrapper.DEST_PHONE    = receiverContact;
        wrapper.DEST_NAME     = receiverName;
        wrapper.MSG_BODY      = messageBody;//'[유니세프] 안녕하세요? 이지은 후원자님. 그동안 어린이들을 위해 보내주신 사랑에 진심으로 감사드립니다♥ 후원자님 덕분에 많은 어린이들에게 생명과 희망을 선물할 수 있었습니다. 요청하신 대로 오늘 후원에 대한 종료 처리를 해드렸으며, 후원자님의 사랑을 잊지 않겠습니다. 따뜻한 인연으로 다시 함께할 날을 기대하며 문의하실 점이 있으면 언제든지 연락 주십시오. 더불어 후원 종료 후에도 어린이 관련 소식을 계속 받아 보길 원하시면 아래 링크를 눌러 수신 동의를 부탁드립니다. ▶어린이 소식 받아 보기: https://www.unicef.or.kr/#UnicefNewsletter 또한 추후 다시 후원 참여를 원하시는 경우 아래 링크를 통해 빠르게 참여가 가능합니다. ▶어린이에게 다시 도움주기: https://www.unicef.or.kr/donate 후원자님과 다시 함께할 날을 기다리겠습니다. 앞으로도 유니세프가 발전된 모습을 보일 수 있도록 설문조사를 준비했습니다. 잠시 시간 내 소중한 의견을 부탁드리겠습니다. 함께해 주신 후원자님의 따뜻한 마음에 진심으로 감사드립니다. 유니세프 한국위원회 드림';
        wrapper.TEMPLATE_CODE = templateCode;//'stop_donationsurvey1';
        wrapper.RE_BODY       = messageBody; 
        wrapper.SEQ           = '1';
        wrapper.CONTENTS      = System.JSON.serialize(getMessageContent(templateCode));//'{\"extra\":{\"msg_type\":\"ai\"},\"button\":[{\"name\":\"설문조사 참여하기\",\"type\":\"WL\",\"url_mobile\":\"https://survey.unicef.or.kr/survey.jsp?p=178&r=02&user_id=afcdbdea2714aaa39bd1b32cf53feea2\",\"url_pc\":\"https://survey.unicef.or.kr/survey.jsp?p=178&r=02&user_id=afcdbdea2714aaa39bd1b32cf53feea2\"}]}';

        if_list.add(wrapper);

        WrapperSend item = new WrapperSend();
        item.IF_LIST = if_list;

        HttpResponse res = new KOR_IF_UTIL('IF_BIZ_001').webCallout(null, null, System.JSON.serialize(item), null, 10000, true);
    }

    public static Map<String, Object> getMessageContent(String templateCode){
        Map<String, Object> mapMessageContent = new Map<String, Object>();
        
        KOR_Template__c targetTemplate = KOR_MessageSendModalController.getTemplate(templateCode);
        mapMessageContent.put('extra', new Map<String, Object>{'msg_type' => targetTemplate.KOR_Message_Type__c});
        
        Map<String, String> mapButton = new Map<String, String>();
        List<Map<String, String>> listButton = new List<Map<String, String>>();

        for(Integer i = 1; i <= 4; i++) {
            if(targetTemplate.get('KOR_Button_Name' + i + '__c') != null) {
                mapButton.put('name', (String) targetTemplate.get('KOR_Button_Name' + i + '__c'));
                mapButton.put('type', (String) targetTemplate.get('KOR_Button_Type' + i + '__c'));

                switch on mapButton.get('type') {
                    when  'AC'{
                        mapButton.put('name', '채널 추가');
                    }
                    when 'WL' {
                        mapButton.put('url_pc', (String) targetTemplate.get('KOR_Button_Link_PC' + i + '__c'));
                        mapButton.put('url_mobile', (String) targetTemplate.get('KOR_Button_Link_Mobile' + i + '__c'));
                    }
                }
                listButton.add(mapButton);
                mapButton = new Map<String, String>();
            }
        }

        if(listButton.size() > 0) {
            mapMessageContent.put('button', listButton);
        }
        return mapMessageContent;
    }

    public class WrapperSend {
        List<Object> IF_LIST;
        public WrapperSend() {
            IF_LIST = new List<Object>();
        }
    }

    public class WrapperMMS {
        // [입력값]
        public String SUBJECT;       // 제목
        public String SEND_DATE;     // 발송 희망 시간
        public String DEST_INFO;     // 착신자 정보
        public String MMS_MSG;       // 전송될 메세지 
        public String RESERVED9;     // 세일즈포스 ID
        // [고정값]
        public String USER_ID       = 'uncef1004'; // 회원 ID
        public String SCHEDULE_TYPE = '0';         // 전송 구분
        public String MSG_TYPE      = '0';         // 메세지 타입
        public String DEST_COUNT    = '1';         // 수신자 목록 카운트
        public String CONTENT_DATA  = '';          // 컨텐츠 정보
        public String CONTENT_COUNT = '0';         // 컨텐츠 개수
        public String RESERVED1     = 'ETC';       // 여분 필드1메세지 종류'
        public String CALLBACK      = '027371004'; // 회신번호(보내는 사람 번호)
    }

    
    public class WrapperAlimtalk {
        // [입력값]
        public String CMID;
        public String MSG_KEY;
        public String SEND_TIME;
        public String DEST_PHONE;
        public String DEST_NAME;
        public String MSG_BODY;
        public String TEMPLATE_CODE;
        public String ATTACHED_FILE;
        public String CINFO;
        public String RE_BODY;
        public String SEQ;
        public String CONTENTS;
        // [고정값] 추후 관리정보로 전환 (Metadata)
        public String NATION_CODE = '82';
        public String RE_TYPE     = 'MMS';
        public String MSG_TYPE    = '6';
        public String SEND_PHONE  = '02-737-1004';
        public String TYPE        = 'JSON';
        public String SENDER_KEY  = 'd88deb016f1353709c39bee0767e934da1f4e505';
    }

    public class WrapperEmail {
        // [입력값]
        public String CRM_ID;
        public String TITLE;
        public String CONTENT;
        public String RECEIVER_ALIAS;
        public String FILE_NAME;
        public String VERSIONDATA_URL;
        public String FILE_PASSWORD;

        // [고정값] 추후 관리정보로 전환 (Metadata)
        public String USER_ID = 'unicef';
        public String SENDER  = 'donor@unicef.or.kr';
        public String SENDER_ALIAS = '유니세프한국위원회';
    }
}