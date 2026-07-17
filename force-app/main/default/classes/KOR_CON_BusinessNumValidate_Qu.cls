/**
 * Created by daeu.10 on 2025-07-14.
 */

public with sharing class KOR_CON_BusinessNumValidate_Qu implements Queueable, Database.AllowsCallouts {
    private List<Contact> listContacts; // Insert용
    private Set<Id> setContactIds = new Set<Id>();

    // 업데이트: 트리거에서 처리 대상 Contact Id를 받아 저장
    public KOR_CON_BusinessNumValidate_Qu(Set<Id> setContactIds) {
        this.setContactIds = setContactIds;
    }
    // 생성: 트리거에서 처리 대상 listContacts를 받아 저장
    public KOR_CON_BusinessNumValidate_Qu(List<Contact> listContacts) {
        this.listContacts = listContacts;
    }

    public void execute(QueueableContext context) {
        List<Contact> listNewContacts = new List<Contact>();

        System.debug('사업자등록 큐 시작');
        if (listContacts != null && !listContacts.isEmpty()) {
            System.debug('Insert 컨텍스트 실행');
            Set<Id> setInsertContactIds = new Set<Id>();
            for (Contact objContact : listContacts) {
                setInsertContactIds.add(objContact.Id);
            }
            listNewContacts = [
                    SELECT Id, KOR_Resident_Registration_Number__c, KOR_Validation_Status__c, KOR_Validation_Message__c,
                            //암호화된 사업자번호 필드 추가 및 변경 25.08.14
                            KOR_Business_Number__c
                    FROM Contact
                    WHERE Id IN :setInsertContactIds
            ];

        } else if (setContactIds != null && !setContactIds.isEmpty()) {
            System.debug('Update 컨텍스트 실행');
            listNewContacts = [
                    SELECT Id, KOR_Donor_Type__c, KOR_Resident_Registration_Number__c, KOR_Validation_Status__c, KOR_Validation_Message__c,
                            //암호화된 사업자번호 필드 추가 및 변경 25.08.14 박호연
                            KOR_Business_Number__c
                    FROM Contact
                    WHERE Id IN :setContactIds
            ];
        } else {
            System.debug('처리할 Contact 없음');
            return;
        }

        Map<String, Contact> mapBizNoToContact = new Map<String, Contact>();
        List<String> bizNumbers = new List<String>();

        for (Contact contact : listNewContacts) {
            if (String.isBlank(contact.KOR_Business_Number__c)) continue;
            String bno = contact.KOR_Business_Number__c.replaceAll('-', '');
            bizNumbers.add(bno);
            mapBizNoToContact.put(bno, contact);
        }

        System.debug('사업자등록번호 ::: ' + bizNumbers);

        if (!bizNumbers.isEmpty()) {
            KOR_IF_DATA_GO_BUSINESS_VALIDATE.BizValidation_Input input = new KOR_IF_DATA_GO_BUSINESS_VALIDATE.BizValidation_Input();
            input.b_no = bizNumbers;

            KOR_IF_DATA_GO_BUSINESS_VALIDATE.Output result = KOR_IF_DATA_GO_BUSINESS_VALIDATE.getInstance().execute(input);
            System.debug('result ::: ' + result);
            // 응답이 비어있거나 오류일 경우 처리 중단
            if (result == null || result.data == null) {
                System.debug('API 응답에 data 없음');
                return;
            }
            // 업데이트할 Contact List
            List<Contact> listUpdateContact = new List<Contact>();

            for (KOR_IF_DATA_GO_BUSINESS_VALIDATE.BizValidationResult bizResult : result.data) {
                String bno = bizResult.b_no;               // 사업자번호
                String validStatus = bizResult.b_stt_cd;   // 사업자상태 01: 계속, 02: 휴업, 03: 폐업
                String validMessage;                       // 필드 업데이트용 메시지 01 계속사업자 / 02 휴업자 / 03 폐업자 / 국세청에 등록되지 않은 사업자등록번호입니다.
                if (String.isNotBlank(bizResult.b_stt)) {
                    validMessage = bizResult.b_stt;
                } else if (String.isNotBlank(bizResult.tax_type)) {
                    validMessage = bizResult.tax_type;
                } else {
                    validMessage = '응답 없음';
                }

                System.debug('bno 리스트 ::: ' + bno);
                System.debug('validStatus 리스트 ::: ' + validStatus);
                System.debug('validMessage 리스트 ::: ' + validMessage);

                // 응답된 사업자번호가 대상에 포함되어 있는 경우만 처리
                if (!mapBizNoToContact.containsKey(bno)) continue;

//                // API Result Success
//                if (mapBizNoToContact.containsKey(bno) && (validStatus == '01' || validStatus == '02' || validStatus == '03')) {
//
//                    Contact updateContact = new Contact(
//                            Id = mapBizNoToContact.get(bno),
//                            KOR_Validation_Status__c = '01',            // 성공 :'01'
//                            KOR_Validation_Message__c = validMessage    // 유효성 검사 결과에 따른 메시지
//                    );
//                    System.debug('성공 리스트 ::: ' + updateContact);
//                    listUpdateContact.add(updateContact);
//
//                // API Result Fail
//                } else if (mapBizNoToContact.containsKey(bno) && (validStatus == null || String.isEmpty(validStatus))) {
//
//                    Contact updateContact = new Contact(
//                            Id = mapBizNoToContact.get(bno),
//                            KOR_Validation_Status__c = '02',            // 실패 :'02'
//                            KOR_Validation_Message__c = validMessage    // 유효성 검사 결과에 따른 메시지
//                    );
//                    System.debug('실패 리스트 ::: ' + updateContact);
//                    listUpdateContact.add(updateContact);
//                }
                Contact updateContact = mapBizNoToContact.get(bno);
                updateContact.KOR_Validation_Status__c = (validStatus == '01' || validStatus == '02' || validStatus == '03') ? '01' : '02';
                updateContact.KOR_Validation_Message__c = validMessage;

                listUpdateContact.add(updateContact);
                System.debug('업데이트 대상 ::: ' + updateContact);
            }

            try {
                if (!listUpdateContact.isEmpty()) {
                    if (listContacts == null || listContacts.isEmpty()) {
                        update listUpdateContact; // update 시에만 수행
                    } else {
                        // Insert인 경우 Contact 다시 조회하여 업데이트
                        Set<Id> setContactIdsToUpdate = new Set<Id>();
                        for (Contact con : listUpdateContact) {
                            setContactIdsToUpdate.add(con.Id);
                        }

                        List<Contact> listUpdateTarget = [
                                SELECT Id, KOR_Validation_Status__c, KOR_Validation_Message__c
                                FROM Contact
                                WHERE Id IN :setContactIdsToUpdate
                        ];

                        Map<Id, Contact> mapIdToContact = new Map<Id, Contact>();
                        for (Contact objContact : listUpdateTarget) {
                            mapIdToContact.put(objContact.Id, objContact);
                        }

                        List<Contact> listInsertUpdate = new List<Contact>();

                        for (Contact updatedContact : listUpdateContact) {
                            Contact contactToUpdate = mapIdToContact.get(updatedContact.Id);
                            if (contactToUpdate != null) {
                                contactToUpdate.KOR_Validation_Status__c = updatedContact.KOR_Validation_Status__c;
                                contactToUpdate.KOR_Validation_Message__c = updatedContact.KOR_Validation_Message__c;
                                listInsertUpdate.add(contactToUpdate);
                            }
                        }

                        if (!listInsertUpdate.isEmpty()) {
                            update listInsertUpdate;
                        }
                    }
                }
            }   catch (Exception e) {
                System.debug('사업자등록번호 API 호출 실패: ' + e.getLineNumber() + e.getMessage());
            }
        }
    }
}