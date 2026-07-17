/************************************************************************************
 * File Name       : KOR_CON_Contact_TDTM2
 * Author        : hy.Park
 * Date        : 2025-07-16
 * Tester        :
 * Description     : 유니세프 한국위원회 전용 Contact 트리거 핸들러 (Only After Action)
 * Modification Log
 * ===================================================================================
 * Ver      Date            Author          Modification
 * ===================================================================================
 *  1.0     2025-07-16      hy.Park         Create
 * **********************************************************************************/

global class KOR_CON_Contact_TDTM2 extends npsp.TDTM_RunnableMutable {
    private List<Contact>    listNew {get;set;}
    private List<Contact>    listOld {get;set;}
    private Map<Id, Contact> mapNew  {get;set;}
    private Map<Id, Contact> mapOld  {get;set;}

    private Boolean isAfterInsertActionPass = false;
    private Boolean isAfterUpdateActionPass = false;
    private Boolean isAfterDeleteActionPass = false;

    global override void run(List<SObject> listNew, List<SObject> listOld, npsp.TDTM_Runnable.Action triggerAction, Schema.DescribeSObjectResult objResult, npsp.TDTM_Runnable.DmlWrapper dmlWrapper) {

        // 변수 초기화
        this.listNew = (List<Contact>) listNew;
        this.listOld = (List<Contact>) listOld;

        if (listNew != null) {
            mapNew = new Map<Id, Contact>();
            mapNew.putAll(this.listNew);
        }

        if (listOld != null) {
            mapOld = new Map<Id, Contact>();
            mapOld.putAll(this.listOld);
        }

        // AFTER INSERT Action
        if (triggerAction == npsp.TDTM_Runnable.Action.AfterInsert) {
            System.debug('listNew size > ' + listNew.size());
            if(!isAfterInsertActionPass) {
                setRegistrationNumberInsert();
                changeAccountRecordType();
            }
        }
        // AFTER UPDATE Action
        if (triggerAction == npsp.TDTM_Runnable.Action.AfterUpdate) {
            if(!isAfterUpdateActionPass) {
                updateRelatedAccount();
            }
        }
    }

    private void setRegistrationNumberInsert () {

        try {
            List<Contact> listContacts = new List<Contact>();


            for (Contact newContact : listNew) {
                if(newContact.KOR_Bypass_Validation__c == true) continue;
                // 사업자등록번호 변경된 경우(old != new)
                // 생성할 때 - Status 또는 Message == null
                // 후원자 유형 조건 삭제 25.08.18 박호연
                 if(Trigger.isInsert && newContact.KOR_Business_Number__c != null && newContact.KOR_Validation_Message__c == null && newContact.KOR_Validation_Status__c == null) {
                    System.debug('After Insert : 검증 대상 사업자등록번호 감지');
                    listContacts.add(newContact);
                }
            }
            // 번호 변경 시 Queueable 호출
            if (!listContacts.isEmpty()) {
                System.enqueueJob(new KOR_CON_BusinessNumValidate_Qu(listContacts));
            }
        } catch (Exception e) {
            System.debug('setRegistrationNumberUpdate error(' + e.getLineNumber() + ') ' + e.getStackTraceString());
        }
    }

    private void changeAccountRecordType() {
        Set<Id> setAccountIds = new Set<Id>();

        // AccountId 있는 신규 Contact만 필터
        for (Contact newContact : listNew) {
            if (newContact.AccountId != null && newContact.KOR_Donor_Type__c != 'IN' && newContact.KOR_Donor_Type__c != null) {
                setAccountIds.add(newContact.AccountId);
            }
        }
        if (setAccountIds.isEmpty()) return;
        System.debug('changeAccountRecordType 시작');
        // Household & Organization RecordTypeId 조회
        Map<String, Id> mapRecordTypeIds = new Map<String, Id>();
        for (RecordType objRecordType : [
                SELECT Id, Name
                FROM RecordType
                WHERE SObjectType = 'Account'
                AND Name IN ('Household Account', 'Organization')
        ]) {
            mapRecordTypeIds.put(objRecordType.Name, objRecordType.Id);
        }

        Id householdRecordTypeId = mapRecordTypeIds.get('Household Account');
        Id organizationRecordTypeId = mapRecordTypeIds.get('Organization');
        System.debug('householdRecordTypeId :: ' + householdRecordTypeId);
        System.debug('organizationRecordTypeId :: ' + organizationRecordTypeId);

        // Household Account만 필터
        List<Account> listHouseholds = [
                SELECT Id
                FROM Account
                WHERE Id IN :setAccountIds
                AND RecordTypeId = :householdRecordTypeId
        ];
        if (listHouseholds.isEmpty()) return;

        // RecordType 변경 대상 선별
        List<Account> listToUpdateAccount = new List<Account>();
        Set<Id> setHouseholdAccountIds = new Map<Id, Account>(listHouseholds).keySet();

        for (Contact newContact : listNew) {
            if (setHouseholdAccountIds.contains(newContact.AccountId)) {
                listToUpdateAccount.add(new Account(
                        Id = newContact.AccountId,
                        RecordTypeId = organizationRecordTypeId,
                        Name = newContact.LastName + (newContact.KOR_Donor_Type__c == 'IN' ? ' Household' : ''),
                        Type = newContact.KOR_Donor_Type__c == 'IN' ? 'Household' : null
                ));
            }
        }

        if (!listToUpdateAccount.isEmpty()) {
            System.debug('listToUpdateAccount :: ' + listToUpdateAccount);
            update listToUpdateAccount;
        }
    }

    // Contact Name 바뀐 경우, 또는 recordType 'IN' <-> 그 외 타입으로 바뀐 경우
    // 관련 Account 업데이트
    private void updateRelatedAccount() {
        Set<Id> setAccountIds = new Set<Id>();

        for (Contact newContact : listNew) {
            Contact oldContact = null;
            // Update인 경우에만 oldContact 사용
            if (!Trigger.isInsert && mapOld != null) {
                oldContact = mapOld.get(newContact.Id);
            }

            if(oldContact != null && newContact.AccountId != null && (newContact.LastName != oldContact.LastName || (newContact.KOR_Donor_Type__c != oldContact.KOR_Donor_Type__c && (newContact.KOR_Donor_Type__c == 'IN' || oldContact.KOR_Donor_Type__c == 'IN')))) {
                System.debug('updateRelatedAccount 시작');
                setAccountIds.add(newContact.AccountId);
            }
        }

        if (setAccountIds.isEmpty()) return;

        // Account 조회
        List<Account> listAccounts = [
                SELECT Id
                FROM Account
                WHERE Id IN :setAccountIds
        ];
        if (listAccounts.isEmpty()) return;

        // Record Type 조회
        Map<String, Id> mapRecordTypeIds = new Map<String, Id>();
        for (RecordType objRecordType : [
                SELECT Id, Name
                FROM RecordType
                WHERE SObjectType = 'Account'
                AND Name IN ('Household Account', 'Organization')
        ]) {
            mapRecordTypeIds.put(objRecordType.Name, objRecordType.Id);
        }

        Id householdRecordTypeId = mapRecordTypeIds.get('Household Account');
        Id organizationRecordTypeId = mapRecordTypeIds.get('Organization');

        // Name, RecordType 변경 대상 선별
        List<Account> listToUpdateAccount = new List<Account>();
        Set<Id> setUpdateAccountIds = new Map<Id, Account>(listAccounts).keySet();

        for (Contact newContact : listNew) {
            Contact oldContact = mapOld.get(newContact.Id);
            // Name만 변경된 경우
            if (setUpdateAccountIds.contains(newContact.AccountId) && newContact.LastName != oldContact.LastName && newContact.KOR_Donor_Type__c == oldContact.KOR_Donor_Type__c) {
                listToUpdateAccount.add(new Account(
                        Id = newContact.AccountId,
                        Name = newContact.LastName + (newContact.KOR_Donor_Type__c == 'IN' ? ' Household' : '')
                ));
                System.debug('Name만 변경 :: ' + listToUpdateAccount);
                // Donor Type만 변경 또는 Name도 같이 변경된 경우
            } else if(setUpdateAccountIds.contains(newContact.AccountId) && (newContact.KOR_Donor_Type__c != oldContact.KOR_Donor_Type__c && (newContact.KOR_Donor_Type__c == 'IN' || oldContact.KOR_Donor_Type__c == 'IN'))) {
                listToUpdateAccount.add(new Account(
                        Id = newContact.AccountId,
                        RecordTypeId = newContact.KOR_Donor_Type__c == 'IN' ? householdRecordTypeId : organizationRecordTypeId,
                        Name = newContact.LastName + (newContact.KOR_Donor_Type__c == 'IN' ? ' Household' : ''),
                        Type = newContact.KOR_Donor_Type__c == 'IN' ? 'Household' : null
                ));
                System.debug('Donor Type만 변경 :: ' + listToUpdateAccount);
            }
        }
        // Account update
        if(!listToUpdateAccount.isEmpty()) {
            System.debug('listToUpdateAccount :: ' + listToUpdateAccount);
            update listToUpdateAccount;
        }
    }
/**  25.07.30 트리거에서 액션 버튼으로 변경
* KOR_CON_BusinessNumValidate_Lwc_Qu / KOR_BusinessNumberValidationController / kor_UpdateBusinessNum.html
    // 1. 검증 실패한 경우 -> 생성 안 함.
    // 2. 검증 성공한 경우 -> New Contact & New Relationship 생성
    private void setRegistrationNumberResultAction() {

        List<Contact> contactsToInsert = new List<Contact>();
        List<npe4__Relationship__c> relationsToInsert = new List<npe4__Relationship__c>();

        for (Contact newContact : listNew) {
            Contact oldContact = mapOld != null ? mapOld.get(newContact.Id) : null;
            System.debug('검증 후 newContact ::: ' + newContact);
            System.debug('검증 후 oldContact ::: ' + oldContact);
            System.debug('검증 후 listNew ::: ' + listNew);
            System.debug('검증 후 listOld ::: ' + listOld);
            System.debug('검증 후 oldContact.KOR_Resident_Registration_Number__c ::: ' + oldContact.KOR_Resident_Registration_Number__c);
            System.debug('검증 후 newContact.KOR_Resident_Registration_Number__c ::: ' + newContact.KOR_Resident_Registration_Number__c);

            if (oldContact != null && String.isNotBlank(newContact.KOR_Resident_Registration_Number__c) && newContact.KOR_Donor_Type__c == 'CO' && newContact.KOR_Validation_Status__c != null && newContact.KOR_Validation_Message__c != null) {

                // 업데이트, 검증 성공(KOR_Validation_Status__c = 01) 신규 Contact + Relationship 생성
                if (newContact.KOR_Validation_Status__c == '01') {
                    // Contact 생성
                    Contact objNew = new Contact(
                            LastName = newContact.LastName,
                            FirstName = newContact.FirstName,
                            AccountId = newContact.AccountId,
                            KOR_Resident_Registration_Number__c = newContact.KOR_Resident_Registration_Number__c,
                            Birthdate = newContact.Birthdate,
                            sescore__Gender__c = newContact.sescore__Gender__c,
                            KOR_Donor_Type__c = newContact.KOR_Donor_Type__c,
                            KOR_Complaint_Grade__c = newContact.KOR_Complaint_Grade__c,
                            KOR_Web_Id__c = newContact.KOR_Web_Id__c
                    );
                    contactsToInsert.add(objNew);
                }
            }
        }
        try {
            // DML 수행
            if (!contactsToInsert.isEmpty()) {
                System.debug('Create contactsToInsert : ' + contactsToInsert);
                insert contactsToInsert;

                for (Integer i = 0; i < contactsToInsert.size(); i++) {
                    Contact newContact = listNew[i];
                    Contact inserted = contactsToInsert[i];
                    Contact oldContact = mapOld.get(newContact.Id);

                    // Relation 생성
                    npe4__Relationship__c relation = new npe4__Relationship__c(
                            npe4__Contact__c = inserted.Id,
                            npe4__RelatedContact__c = oldContact.Id,
                            npe4__Type__c = 'Friend',
                            npe4__Status__c = 'Current',
                            npe4__Description__c = '사업자등록번호 변경에 따른 신규 생성'
                    );
                    relationsToInsert.add(relation);
                }
            }

            if (!relationsToInsert.isEmpty()) {
                System.debug('Create relationsToInsert : ' + relationsToInsert);
                insert relationsToInsert;
            }

        }  catch (Exception e) {
            System.debug('Create Contact / Create Relation 실패: ' + e.getLineNumber() + ')\n' + e.getMessage());
        }
    }
    **/
}