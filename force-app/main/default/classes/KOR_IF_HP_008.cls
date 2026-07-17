/*
* @description          : Retrieve donor card news output information.
* @author               : kiyul.kim@daeucna.com
* @date                 : 08-20-2025
* VERSION              AUTHOR                DATE          Description
*   1.0         kiyul.kim@daeucna.com     08/27/2025      Initial Version
*/
public with sharing class KOR_IF_HP_008 implements KOR_IF_UserInterface {
    
    public KOR_IF_HP_008() {}

    public class UserDefineException extends Exception {}

    public Map<String, Object> execute(KOR_IF_ValueObject inputVo, List<String> logger) {
        SavePoint sp    = DataBase.setSavePoint();
        Map<String, Object> rstMap = new Map<String, Object>(); // result
        KOR_IF_ValueRow vo = inputVo.getValueRow(0);

        try{
            String donorId        = KOR_IF_MetaDataHelper.getString2Object(vo.get('donor_id'));
            String withdrawReason = KOR_IF_MetaDataHelper.getString2Object(vo.get('withdraw_reason'));
            String opinion   = KOR_IF_MetaDataHelper.getString2Object(vo.get('opinion')); 

            String enewsConsentStr = KOR_IF_MetaDataHelper.getString2Object(vo.get('enews_consent'));
            Boolean enewsConsent = String.isBlank(enewsConsentStr) ? null : Boolean.valueOf(enewsConsentStr);

            if(String.isBlank(donorId) || String.isBlank(withdrawReason) || enewsConsent == null) {
                throw new KOR_IF_BIZEXCEPTION('필수 파라미터가 누락되었습니다.');
            }

            List<Contact> contactList = [
                SELECT sescore__Supporter_Id__c,
                       KOR_Withdraw_Reason__c,
                       sescore__Email_Consent__c,
                       KOR_Withdraw_Opinion__c
                  FROM Contact
                 WHERE sescore__Supporter_Id__c =: donorId
            ];

            if(contactList.isEmpty() || contactList.size() == 0){
                rstMap.put('resultCode','01');
                rstMap.put('resultMsg','일치하는 후원자 정보를 찾을 수 없습니다.');
                return rstMap;
            }

            Contact contact = contactList[0];

            contact.sescore__Supporter_Id__c = donorId;
            contact.KOR_Withdraw_Reason__c = withdrawReason;
            contact.sescore__Email_Consent__c = enewsConsent;
            contact.KOR_Withdraw_Opinion__c =opinion;

            update contact;

            rstMap.put('resultCode','00');
            rstMap.put('resultMsg','success');

        }catch(Exception e){
            System.debug(e.getLineNumber());
            System.debug(e.getMessage());
            DataBase.rollback(sp);
            throw new UserDefineException('KOR_IF_HP_008 실행 중 오류: ' + e.getMessage());
        }
        return rstMap;
    }
}