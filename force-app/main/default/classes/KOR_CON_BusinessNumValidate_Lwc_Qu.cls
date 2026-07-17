/**
 * @name        KOR_CON_BusinessNumValidate_Lwc_Qu
 * @author      hy.Park
 * @createdDate 2025-07-30
 * @description LWC 버튼에서 호출되는 단일 Contact 유효성 검증 및 새로운 Contact + 관계 생성용 Queueable
 */
public with sharing class KOR_CON_BusinessNumValidate_Lwc_Qu implements Queueable, Database.AllowsCallouts {

    private Id contactId;
    private String businessNumber;

    public KOR_CON_BusinessNumValidate_Lwc_Qu(Id contactId, String businessNumber) {
        this.contactId = contactId;
        this.businessNumber = businessNumber;
    }

    public void execute(QueueableContext context) {
        System.debug('사업자번호 단건 검증 큐 시작');

        if (contactId == null || String.isBlank(businessNumber)) {
            System.debug('파라미터 누락');
            return;
        }

        String cleanBno = businessNumber.replaceAll('-', '');
        KOR_IF_DATA_GO_BUSINESS_VALIDATE.BizValidation_Input input = new KOR_IF_DATA_GO_BUSINESS_VALIDATE.BizValidation_Input();
        input.b_no = new List<String>{ cleanBno };

        KOR_IF_DATA_GO_BUSINESS_VALIDATE.Output result = KOR_IF_DATA_GO_BUSINESS_VALIDATE.getInstance().execute(input);
        System.debug('사업자번호 유효성 결과: ' + result);

        if (result == null || result.data == null || result.data.isEmpty()) {
            System.debug('사업자번호 응답 없음 또는 실패');
            return;
        }

        KOR_IF_DATA_GO_BUSINESS_VALIDATE.BizValidationResult bizResult = result.data[0];
        String statusCode = bizResult.b_stt_cd;
        String statusText = String.isNotBlank(bizResult.b_stt) ? bizResult.b_stt : bizResult.tax_type;

        try {
            // 기존 Contact 조회
            Contact originContact = [
                    SELECT Id, FirstName, LastName, AccountId, Email, Phone, KOR_Donor_Type__c, Birthdate, sescore__Gender__c, KOR_Complaint_Grade__c, KOR_Web_Id__c,
                           // 암호화된 주민등록번호/사업자번호 필드 추가 25.08.14 박호연
                           KOR_Resident_Registration_Number__c, KOR_Bypass_Validation__c, KOR_ResidentRegistrationNumber_Encrypted__c, KOR_Business_Number__c
                    FROM Contact
                    WHERE Id = :contactId
                    LIMIT 1
            ];

            if(originContact != null) {
                setRegistrationNumberResultAction(originContact, cleanBno, statusCode, statusText);
            }

        } catch (Exception e) {
            System.debug('Queueable 처리 중 오류: ' + e.getLineNumber() + ' / ' + e.getMessage());
        }
    }

    /**
     * @description 유효성 검증 성공 후 새로운 Contact 및 관계 생성
     */
    private void setRegistrationNumberResultAction(Contact originContact, String cleanBno, String statusCode, String statusText) {
        try {
            // 새 Contact 생성
            Contact newContact = new Contact(
                    LastName                         = originContact.LastName,
                    FirstName                        = originContact.FirstName,
                    AccountId                        = originContact.AccountId,
                    Birthdate                        = originContact.Birthdate,
                    sescore__Gender__c               = originContact.sescore__Gender__c,
                    KOR_Donor_Type__c                = originContact.KOR_Donor_Type__c,
                    KOR_Complaint_Grade__c           = originContact.KOR_Complaint_Grade__c,
                    KOR_Web_Id__c                    = originContact.KOR_Web_Id__c,
                    // 기존 KOR_Resident_Registration_Number__c 미사용으로 삭제. 암호화된 KOR_ResidentRegistrationNumber_Encrypted__c, KOR_Business_Number__c 로 매핑 변경 25.08.14 박호연
                    KOR_ResidentRegistrationNumber_Encrypted__c = originContact.KOR_ResidentRegistrationNumber_Encrypted__c,
                    KOR_Business_Number__c = cleanBno,
                    KOR_Bypass_Validation__c = true,
                    KOR_Validation_Status__c = (statusCode == '01' || statusCode == '02' || statusCode == '03') ? '01' : '02',
                    KOR_Validation_Message__c = statusText
            );
            insert newContact;
            System.debug('새 Contact 생성됨: ' + newContact.Id);

            // Relationship 생성
            npe4__Relationship__c relation = new npe4__Relationship__c(
                    npe4__Contact__c        = originContact.Id,
                    npe4__RelatedContact__c = newContact.Id,
                    npe4__Type__c           = 'Other',
                    npe4__Status__c         = 'Former',
                    // 이전 사업자번호와 신규 사업자 번호 메모 추가 25.08.14 박호연
                    npe4__Description__c    =  '🔵사업자등록번호 변경에 따른 신규 생성\n' + '🔹이전 사업자번호 : ' + originContact.KOR_Business_Number__c + '\n' + '🔹신규 사업자번호 : ' + newContact.KOR_Business_Number__c
            );
            insert relation;
            System.debug('관계 생성됨: ' + relation.Id);

        } catch (Exception e) {
            System.debug('Contact/Relationship 생성 중 오류: ' + e.getLineNumber() + ') ' + e.getMessage());
        }
    }
}