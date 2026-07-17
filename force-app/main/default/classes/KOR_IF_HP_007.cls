/*
* @description          : 1:1 inquiry history from homepage
* @author               : kdw0737@daeucna.com
* @date                 : 08-27-2025
* VERSION              AUTHOR                DATE          Description
*   1.0         kdw0737@daeucna.com     08/27/2025      Initial Version
*/
public with sharing class KOR_IF_HP_007 implements KOR_IF_UserInterface {

    public KOR_IF_HP_007(){}

    public class UserDefineException extends Exception {}

    public Map<String, Object> execute(KOR_IF_ValueObject inputVo, List<String> logger) {
        Map<String, Object> rstMap = new Map<String, Object>(); // result
        KOR_IF_ValueRow vo = inputVo.getValueRow(0);
        
        try {
            // 1. request parameter
            String donorId = KOR_IF_MetaDataHelper.getString2Object(vo.get('donor_id'));
            String caseId = KOR_IF_MetaDataHelper.getString2Object(vo.get('case_id'));
            String category = KOR_IF_MetaDataHelper.getString2Object(vo.get('category'));
            String subject = KOR_IF_MetaDataHelper.getString2Object(vo.get('subject'));
            String content = KOR_IF_MetaDataHelper.getString2Object(vo.get('content'));
            String type = KOR_IF_MetaDataHelper.getString2Object(vo.get('type'));

            if(String.isBlank(donorId) || String.isBlank(caseId) || String.isBlank(category) || 
               String.isBlank(subject) || String.isBlank(content) || String.isBlank(type)) {
                throw new KOR_IF_BIZEXCEPTION('필수 파라미터가 누락되었습니다.');
            }

            // 2. insert case
            Case newCase = new Case();
            newCase.ContactId = donorId;
            newCase.sescore__Case_Id__c = caseId;
            newCase.KOR_Inquiry_Type__c = category;
            newCase.Subject = subject;
            if (type != null && type.equals('Q')) {
                newCase.Description = content;
            } else {
                newCase.KOR_Inquiry_Content__c = content;
            }

            insert newCase;

            List<Contact> contact = [
                SELECT sescore__Supporter_Id__c
                FROM Contact
                WHERE Id = :donorId
            ];

            // 3. result mapping
            rstMap.put('donor_id', contact[0].sescore__Supporter_Id__c ?? '');
            rstMap.put('case_id', caseId ?? '');
            rstMap.put('resultCode', '00');
            rstMap.put('resultMsg', '성공');

        } catch (Exception e) {
            System.debug(e.getMessage());
            throw new UserDefineException('KOR_IF_HP_007 실행 중 오류: ' + e.getMessage());
        }

        return rstMap;
    }
}