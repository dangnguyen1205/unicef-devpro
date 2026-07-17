global class KOR_CIH_TriggerHandler_TDTM1 extends npsp.TDTM_RunnableMutable {
    
    private List<KOR_Certificate_Issuerance_History__c>    listNew {get;set;}
    private List<KOR_Certificate_Issuerance_History__c>    listOld {get;set;}
    private Map<Id, KOR_Certificate_Issuerance_History__c> mapNew  {get;set;}
    private Map<Id, KOR_Certificate_Issuerance_History__c> mapOld  {get;set;}
    
    global override void run(List<SObject> listNew, List<SObject> listOld, npsp.TDTM_Runnable.Action triggerAction, Schema.DescribeSObjectResult objResult, npsp.TDTM_Runnable.DmlWrapper dmlWrapper) {
        // 변수 초기화
        this.listNew = (List<KOR_Certificate_Issuerance_History__c>) listNew;
        this.listOld = (List<KOR_Certificate_Issuerance_History__c>) listOld;

        if (listOld != null) {
            mapOld = new Map<Id, KOR_Certificate_Issuerance_History__c>();
            mapOld.putAll(this.listOld);
        }

        if (listNew != null) {
            mapNew = new Map<Id, KOR_Certificate_Issuerance_History__c>();
            mapNew.putAll(this.listNew);
        }

        // BEFORE INSERT Action
        if (triggerAction == npsp.TDTM_Runnable.Action.BeforeInsert) {
            system.debug('KOR_CIH_TriggerHandler_TDTM1 access');
            // 필요 시 관련 로직 기재
            doSetDefaultValue();
            insertRegistrationNumOrBusinessNum();
        }

        // BEFORE UPDATE Action
        if (triggerAction == npsp.TDTM_Runnable.Action.BeforeUpdate) {
            system.debug('KOR_CIH_TriggerHandler_TDTM1 access');
            // 필요 시 관련 로직 기재
            doSetDefaultValue();
            doSetIssueranceNumber();
            updateRegistrationNumOrBusinessNum();
        }
    }

    private void doSetDefaultValue() {
        Map<String, String> mapCertificateTypePicklist = KOR_UTIL_ExcelUpload.getMapPicklist('KOR_Certificate_Issuerance_History__c', 'KOR_Certificate_Type__c', false);
        
        List<Id> listContactIds = new List<Id>();
        Map<Id, Contact> mapContactIds = new Map<Id, Contact>();

        for(KOR_Certificate_Issuerance_History__c newCertificate : listNew) {
            if(newCertificate.KOR_Contact__c != null) {
                listContactIds.add(newCertificate.KOR_Contact__c);
            }
        }   

        mapContactIds.putAll(KOR_UTIL_ExcelUpload.getContactListById(listContactIds));

        String yyyyMMddToday = system.now().format('yyyyMMdd');

        for(KOR_Certificate_Issuerance_History__c newCertificate : listNew) {
            system.debug('mapContactIds.get(newCertificate.KOR_Contact__c) : ' + mapContactIds.get(newCertificate.KOR_Contact__c));
            // 명명 규칙에 따라 Name 필드 값 세팅
            // ex : '20250724_기부금영수증_0000001(김후원자)'  --- format : '{yyyyMMdd}_{KOR_Certificate_Type__c(label)}_{KOR_Contact__r.sescore__Supporter_Id__c}({KOR_Contact__r.Name})'
            newCertificate.Name = yyyyMMddToday 
                                + '_' +  mapCertificateTypePicklist.get(newCertificate.KOR_Certificate_Type__c) 
                                + '_' + mapContactIds.get(newCertificate.KOR_Contact__c).sescore__Supporter_Id__c 
                                + '(' + mapContactIds.get(newCertificate.KOR_Contact__c).Name +')';

            if(newCertificate.KOR_Is_Excel_Uploaded__c) {
                newCertificate.Name += '_Excel';
            }
        }
    }

    /**
     * @description Before Insert:
     *  - 연결된 Contact의 주민/사업자번호가 값이 있으면 그대로 세팅.
     *  - 값이 없으면 건드리지 않음.
     */
    private void insertRegistrationNumOrBusinessNum() {
        if (listNew == null || listNew.isEmpty()) return;

        // 대상 Contact Id 수집
        Set<Id> setContactIds = new Set<Id>();
        for (KOR_Certificate_Issuerance_History__c listCIH : listNew) {
            if (listCIH.KOR_Contact__c != null) {
                setContactIds.add(listCIH.KOR_Contact__c);
            }
        }
        if (setContactIds.isEmpty()) return;

        // Contact 일괄 조회 (Encrypted 필드 WHERE 불가)
        // → Id IN :setContactIds 로만 필터링
        Map<Id, Contact> mapIdToContact = new Map<Id, Contact>([
                SELECT Id,
                        KOR_ResidentRegistrationNumber_Encrypted__c,
                        KOR_Business_Number__c
                FROM   Contact
                WHERE  Id IN :setContactIds
        ]);

        if(mapIdToContact.isEmpty()) return;

        for (KOR_Certificate_Issuerance_History__c newListCIH : listNew) {
            if (newListCIH.KOR_Contact__c == null) continue;

            Contact objContact = mapIdToContact.get(newListCIH.KOR_Contact__c);
            if (objContact == null) continue;

            // 주민등록번호: Contact 값이 있을 때만 세팅
            if (!String.isBlank(objContact.KOR_ResidentRegistrationNumber_Encrypted__c)) {
                newListCIH.KOR_ResidentRegistrationNumber_Encrypted__c = objContact.KOR_ResidentRegistrationNumber_Encrypted__c;
            }
            // 사업자등록번호: Contact 값이 있을 때만 세팅
            if (!String.isBlank(objContact.KOR_Business_Number__c)) {
                newListCIH.KOR_Business_Number__c = objContact.KOR_Business_Number__c;
            }
        }
    }

    /**
     * @description Before Update:
     *  - 연결 Contact가 변경된 경우: Contact 기준으로 무조건 재동기화(단, Contact 값이 있을 때만).
     *  - 연결 Contact 동일한 경우: Contact 값이 존재하고, 이력의 현재 값과 **다를 때만** 덮어쓰기.
     *  - Null/Blank 로 덮어쓰지 않음.
     */
    private void updateRegistrationNumOrBusinessNum() {
        if (listNew == null || listNew.isEmpty()) return;

        // 대상 Contact Id 수집
        Set<Id> setContactIds = new Set<Id>();
        for (KOR_Certificate_Issuerance_History__c listCIH : listNew) {
            if (listCIH.KOR_Contact__c != null) {
                setContactIds.add(listCIH.KOR_Contact__c);
            }
        }
        if (setContactIds.isEmpty()) return;

        // Contact 일괄 조회 (Encrypted 필드 WHERE 불가)
        // → Id IN :setContactIds 로만 필터링
        Map<Id, Contact> mapIdToContact = new Map<Id, Contact>([
                SELECT Id,
                        KOR_ResidentRegistrationNumber_Encrypted__c,
                        KOR_Business_Number__c
                FROM   Contact
                WHERE  Id IN :setContactIds
        ]);

        if(mapIdToContact.isEmpty()) return;

        for (KOR_Certificate_Issuerance_History__c newListCIH : listNew) {
            KOR_Certificate_Issuerance_History__c oldCIH  = (mapOld != null) ? mapOld.get(newListCIH.Id) : null;

            if (newListCIH.KOR_Contact__c == null) continue;

            Contact objContact = mapIdToContact.get(newListCIH.KOR_Contact__c);
            if (objContact == null) continue;

            // 연결된 Contact가 변경된 경우 → Contact 값이 존재하면 무조건 세팅
            if (oldCIH != null && oldCIH.KOR_Contact__c != newListCIH.KOR_Contact__c) {
                if (!String.isBlank(objContact.KOR_ResidentRegistrationNumber_Encrypted__c)) {
                    newListCIH.KOR_ResidentRegistrationNumber_Encrypted__c = objContact.KOR_ResidentRegistrationNumber_Encrypted__c;
                }
                if (!String.isBlank(objContact.KOR_Business_Number__c)) {
                    newListCIH.KOR_Business_Number__c = objContact.KOR_Business_Number__c;
                }
                continue;
            }

            // Contact 동일: 값이 있고 서로 다를 때
            if (!String.isBlank(objContact.KOR_ResidentRegistrationNumber_Encrypted__c) && newListCIH.KOR_ResidentRegistrationNumber_Encrypted__c != objContact.KOR_ResidentRegistrationNumber_Encrypted__c) {
                newListCIH.KOR_ResidentRegistrationNumber_Encrypted__c = objContact.KOR_ResidentRegistrationNumber_Encrypted__c;
            }

            if (!String.isBlank(objContact.KOR_Business_Number__c) && newListCIH.KOR_Business_Number__c != objContact.KOR_Business_Number__c) {
                newListCIH.KOR_Business_Number__c = objContact.KOR_Business_Number__c;
            }
        }
    }

    private void doSetIssueranceNumber() {
        // 발송방법 별 '발행전' -> '발행중'으로 변경된 데이터에 대하여 발행번호를 채번해 세팅한다. 
        Map<Id, Integer> mapIssueranceSeqById = new Map<Id, Integer>();
        Map<String, Integer> mapIssueranceSeqByType = KOR_UTIL_Certificate.getMaxSequenceByType();
        Integer issueranceSequence = null;
        Boolean isNumberingTarget = false;

        for(KOR_Certificate_Issuerance_History__c newCertificate : listNew) {
            if(String.isNotBlank(newCertificate.KOR_Issuerance_Number__c) || mapOld == null) {
                continue;
            }

            isNumberingTarget = (newCertificate.KOR_Request_DM__c && mapOld.get(newCertificate.Id).KOR_DM_Status__c != null && mapOld.get(newCertificate.Id).KOR_DM_Status__c == 'Waiting' && newCertificate.KOR_DM_Status__c == 'InProgress') 
                             || (newCertificate.KOR_Request_Fast_DM__c && mapOld.get(newCertificate.Id).KOR_Fast_DM_Status__c != null && mapOld.get(newCertificate.Id).KOR_Fast_DM_Status__c == 'Waiting' && newCertificate.KOR_Fast_DM_Status__c == 'InProgress')
                             || (newCertificate.KOR_Request_Email__c && mapOld.get(newCertificate.Id).KOR_Email_Status__c != null && mapOld.get(newCertificate.Id).KOR_Email_Status__c == 'Waiting' && newCertificate.KOR_Email_Status__c == 'InProgress')
                             || (newCertificate.KOR_Request_Fax__c && mapOld.get(newCertificate.Id).KOR_Fax_Status__c != null && mapOld.get(newCertificate.Id).KOR_Fax_Status__c == 'Waiting' && newCertificate.KOR_Fax_Status__c == 'InProgress');
            
            if(isNumberingTarget) {
                newCertificate.KOR_Serial_Number__c = mapIssueranceSeqById.get(newCertificate.KOR_Certificate_Type__c) + 1;
                newCertificate.KOR_Issuerance_Number__c   = DateTime.now().format('yyyyMM') + '_' + String.valueOf(newCertificate.KOR_Serial_Number__c).leftPad(7, '0') + newCertificate.KOR_Certificate_Type__c;
                mapIssueranceSeqById.put(newCertificate.KOR_Certificate_Type__c, Integer.valueOf(newCertificate.KOR_Serial_Number__c));
            }
        }
    }
}