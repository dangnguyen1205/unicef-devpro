public without sharing class KOR_UTIL_Template {

    // 배치 실행 기준 : Template
    // 배치 쿼리 조건 : setSendHitoryIds 
    // 현재 클래스에서 해줘야 할 일
    // 발송 내용을 각 변수에 맞게 치환하는 일
    // 발송 시작 채널 : 자동화, 화면 개별 발송
    //      - Contact
    //      - Case
    //      - 일시후원 (Gift)
    //      - 정기후원 (Pledge)
    //      - 임시 정기후원(Temp Pledge)
    //      - 리워드 발송관리
    // 단순 이력 플래그 관리? 예를 들어, 증명서 발송인 경우 이메일, 팩스 발송 이력이 남아야 함. 이때 해당 플래그 값을 관리하면 KOR_Send History__c 에서 처리 안 해도 됨 -> 결과 업데이트까지 완료 가능

    // 자동 발송 Test Case : 기부금영수증, 결제실패
    // 개별 발송 Test Case : 일시중단, 후원중단, 설문

    // 다른 페이지에서(ex Contact) SObject 특화 템플릿 선택 필요 시 해당 레코드 선택 선행 필요 (바꿀 수는 없음)
    
    /* 필요 메소드 */
    // Send History에 기재할 Message Body Generate
    // [전제 메소드]
    // 1. KOR_Template__c 내 Content__c 필드 내 치환 영역을 Template Variable을 참조하여 치환 처리.
    //     (1) KOR_Template__c 조회
    //     (2) KOR_Template_Variable__c 조회
    //     (3) (후순) TODAY 등 공통 변수 조회
    // 2. 각 기반 레코드 필드값을 기반으로 Variable 매핑하는 구조 만들기
    
    //
    public static Map<Id, KOR_Template__c> getTemplateMap(Set<Id> setTemplateIds) {
        Map<Id, KOR_Template__c> templateMap = new Map<Id, KOR_Template__c>();
        templateMap.putAll(getTemplateList(setTemplateIds));
        return templateMap;
    }

    public static Map<Id, List<KOR_Template_Variable__c>> getTemplateVariableMap(Set<Id> setTemplateIds) {
        Map<Id, List<KOR_Template_Variable__c>> templateVariableMap = new Map<Id, List<KOR_Template_Variable__c>>();
        List<KOR_Template_Variable__c> valueList; 

        for(KOR_Template_Variable__c variable : getTemplateVariableList(setTemplateIds)) {
            valueList = templateVariableMap.get(variable.KOR_Template__c);

            if(valueList == null) {
                valueList = new List<KOR_Template_Variable__c>();
            }
            valueList.add(variable);
            templateVariableMap.put(variable.KOR_Template__c, valueList);
        }

        return templateVariableMap;
    }
    

    // 대상 발송 템플릿 조회 
    public static List<KOR_Template__c> getTemplateList(Set<Id> setTemplateIds) {
        List<KOR_Template__c> result = new List<KOR_Template__c>();
        result = [
                SELECT Id
                     , KOR_Template_Code__c
                     , KOR_Template_Type__c
                     , KOR_SObject_Api__c
                     , KOR_Is_Active__c
                     , KOR_Subject__c
                    //  , KOR_Template_Content__c // Body로 변경할지?
                FROM   KOR_Template__c
                WHERE  Id IN :setTemplateIds
                ORDER BY KOR_Template_Code__c ASC
        ];
        return result;
    }


    // 발송 템플릿 변수 조회
    public static List<KOR_Template_Variable__c> getTemplateVariableList(Set<Id> setTemplateIds) {
        List<KOR_Template_Variable__c> listTemplateVariable = new List<KOR_Template_Variable__c>();
        listTemplateVariable = [
                SELECT Id
                     , KOR_Template__c
                     , KOR_Order__c
                     , KOR_Variable_Api__c
                     , KOR_Is_Active__c
                     , KOR_SObject_Api__c
                     , KOR_Field_Api__c
                     , KOR_Is_Lookup__c
                     , KOR_Lookup_SObject__c
                     , KOR_Lookup_Field__c
                FROM   KOR_Template_Variable__c
                WHERE  KOR_Template__c IN :setTemplateIds
                AND    KOR_Is_Active__c = true
                ORDER BY KOR_Template__r.KOR_Template_Code__c, KOR_Order__c ASC
        ];
        return listTemplateVariable;
    }

    public static Map<Id, Contact> getMapContact(Set<Id> setContactIds) {
        Map<Id, Contact> mapContact = new Map<Id, Contact>();
        mapContact.putAll([SELECT Id, Name, sescore__Supporter_Id__c FROM Contact WHERE Id IN :setContactIds]);
        return mapContact;
    }

    public static void doSetMessageBody(List<KOR_Send_History__c> listSendHistory) {
        Set<Id> setTemplateIds = new Set<Id>();
        Set<Id> setContactIds  = new Set<Id>();

        for(KOR_Send_History__c objSendHistory : listSendHistory) {
            setContactIds.add(objSendHistory.KOR_Contact__c);
            setTemplateIds.add(objSendHistory.KOR_Template__c);
        }

        Map<Id, Contact> mapContact = getMapContact(setContactIds);
        Map<Id, KOR_Template__c> mapTemplate = getTemplateMap(setTemplateIds);
        Map<Id, List<KOR_Template_Variable__c>> mapTemplateVariables = getTemplateVariableMap(setTemplateIds);

        Map<String, String> mapMessageBinding = new Map<String, String>();

        Contact targetContact;
        String  messageBody;

        for(KOR_Send_History__c sendHistory : listSendHistory) {
            // messageBody = mapTemplate.get(sendHistory.KOR_Template__c).KOR_Template_Content__c;
 
            targetContact  = mapContact.get(sendHistory.KOR_Contact__c);

            for(KOR_Template_Variable__c variables : mapTemplateVariables.get(sendHistory.KOR_Template__c)){ 
                messageBody.replace('{' + variables.KOR_Variable_Api__c + '}', (String) targetContact.get(variables.KOR_Field_Api__c));
            }
            sendHistory.KOR_Message_Description__c = messageBody;
        }
    }
}