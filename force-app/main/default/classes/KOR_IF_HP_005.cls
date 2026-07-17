/*
* @description          : Integration of Donation Receipt Issuance Application Information in My Page
* @author               : kdw0737@daeucna.com
* @date                 : 08-18-2025
* VERSION              AUTHOR                DATE          Description
*   1.0         kdw0737@daeucna.com     08/18/2025      Initial Version
*/
public with sharing class KOR_IF_HP_005 implements KOR_IF_UserInterface {

    public KOR_IF_HP_005() {}

    public class UserDefineException extends Exception {}

    public Map<String, Object> execute(KOR_IF_ValueObject inputVo, List<String> logger) {
        Map<String, Object> rstMap = new Map<String, Object>(); // findContactList
        KOR_IF_ValueRow vo = inputVo.getValueRow(0);
        
        Savepoint sp = Database.setSavepoint(); // set savepoint
        
        try {
            // 1. request parameter
            String donorId = KOR_IF_MetaDataHelper.getString2Object(vo.get('donor_id'));
            String certificateType = KOR_IF_MetaDataHelper.getString2Object(vo.get('certificate_type')); // 'PA'
            Date startDate = KOR_IF_MetaDataHelper.getDate2String(KOR_IF_MetaDataHelper.getString2Object(vo.get('start_date'))); // 'yyyy - MM -dd'
            Date endDate = KOR_IF_MetaDataHelper.getDate2String(KOR_IF_MetaDataHelper.getString2Object(vo.get('end_date'))); // 'yyyy - MM - dd'
            String requestInterval = KOR_IF_MetaDataHelper.getString2Object(vo.get('request_interval')); // 'Month'
            Boolean isResidentDisplay = KOR_IF_MetaDataHelper.getBoolean2String(KOR_IF_MetaDataHelper.getString2Object(vo.get('is_resident_display')));
            Boolean isRequestEmail = KOR_IF_MetaDataHelper.getBoolean2String(KOR_IF_MetaDataHelper.getString2Object(vo.get('is_request_email')));
            Boolean isRequestDm = KOR_IF_MetaDataHelper.getBoolean2String(KOR_IF_MetaDataHelper.getString2Object(vo.get('is_request_dm')));
            Boolean isRequestFax = KOR_IF_MetaDataHelper.getBoolean2String(KOR_IF_MetaDataHelper.getString2Object(vo.get('is_request_fax')));
            String faxNumber = KOR_IF_MetaDataHelper.getString2Object(vo.get('fax_number'));

            // 2. find Donor ID
            Id contactId = getContactId(donorId);

            // 3. insert KOR_Certificate_Issuerance_History__c
            KOR_Certificate_Issuerance_History__c certificateHistory = new KOR_Certificate_Issuerance_History__c();
            certificateHistory.KOR_Contact__c = contactId;
            certificateHistory.KOR_Certificate_Type__c = certificateType;
            certificateHistory.KOR_Start_Date__c = startDate;
            certificateHistory.KOR_End_Date__c = endDate;
            certificateHistory.KOR_Request_Interval__c = requestInterval;
            certificateHistory.KOR_Is_Resident_Display__c = isResidentDisplay;
            certificateHistory.KOR_Request_Email__c = isRequestEmail;
            certificateHistory.KOR_Request_DM__c = isRequestDm;
            certificateHistory.KOR_Request_Fax__c = isRequestFax;

            insert certificateHistory;

            // TODO : 정의서 나오면 수정 필요 
            rstMap.put('findContactListCode', '00');
            rstMap.put('findContactListMsg', '성공');

        } catch (Exception e) {
            System.debug(e.getMessage());
            Database.rollback(sp);
            throw new UserDefineException('KOR_IF_HP_005 실행 중 오류: ' + e.getMessage());
        }

        return rstMap;
    }

    public static Id getContactId(String donorId){
        Id findContactListContactId = null;
        
        try {
            List<Contact> findContactList = [
                SELECT Id
                FROM Contact
                WHERE sescore__Supporter_Id__c = :donorId
            ];

            if(findContactList.size() == 1){
                findContactListContactId = findContactList[0].Id;
            } else if (findContactList.size() == 0) {
                throw new KOR_IF_BizException('일치하는 후원자 정보를 찾을 수 없습니다.');
            } else{
                throw new KOR_IF_BizException('일치하는 후원자 정보가 여러명입니다.');
            }
        } catch (Exception e) {
            System.debug(e.getMessage());
            throw new UserDefineException('KOR_IF_HP_005 실행 중 오류:' + e.getMessage());
        }

        return findContactListContactId;
    }
}