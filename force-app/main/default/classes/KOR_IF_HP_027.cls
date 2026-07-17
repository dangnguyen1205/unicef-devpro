/*
* @description          : Retrieve donor card news output information.
* @author               : kiyul.kim@daeucna.com
* @date                 : 08-20-2025
* VERSION              AUTHOR                DATE          Description
*   1.0         kiyul.kim@daeucna.com     08/27/2025      Initial Version
*/
public with sharing class KOR_IF_HP_027 implements KOR_IF_UserInterface {
    
    public KOR_IF_HP_027() {}

    public class UserDefineException extends Exception {}

    public Map<String, Object> execute(KOR_IF_ValueObject inputVo, List<String> logger) {
        SavePoint sp    = DataBase.setSavePoint();
        Map<String, Object> rstMap = new Map<String, Object>(); // result

        KOR_IF_ValueRow vo = inputVo.getValueRow(0);

        try{
            String donorId = KOR_IF_MetaDataHelper.getString2Object(vo.get('donor_id'));
            List<sescore__Mandate__c> mandateList = [
                SELECT Id,
                        sescore__Payment_Method__c,
                        KOR_Bank_Card_Holder_Name__c,
                        KOR_Bank_Card_Name__r.Name,
                        KOR_Account_Card_Number__c,
                        KOR_Resident_Registration_Number__c,
                        KOR_Card_Expiry__c
                FROM sescore__Mandate__c
                WHERE sescore__Contact__r.sescore__Supporter_Id__c = : donorId
            ];
            
            if(mandateList.isEmpty() || mandateList.size() == 0){
                rstMap.put('resultCode', '01');
                rstMap.put('resultMsg', '일치하는 후원자 정보를 찾을 수 없습니다.');

                return rstMap;
            }

            List<Map<String, Object>> resultList = new List<Map<String, Object>>();
            for(sescore__Mandate__c m : mandateList) {
                Map<String, Object> row = new Map<String, Object>();
                row.put('payment_id', String.valueOf(m.Id));
                row.put('payment_type', String.valueOf(m.sescore__Payment_Method__c));
                row.put('owner_name', String.valueOf(m.KOR_Bank_Card_Holder_Name__c));
                row.put('company_name', (m.KOR_Bank_Card_Name__r != null) ? String.valueOf(m.KOR_Bank_Card_Name__r.Name) : null);
                row.put('payment_number', String.valueOf(m.KOR_Account_Card_Number__c));
                row.put('registration_number', String.valueOf(m.KOR_Resident_Registration_Number__c));
                row.put('expired_date', String.valueOf(m.KOR_Card_Expiry__c));
                resultList.add(row);
            }

            rstMap.put('resultCode', '00');
            rstMap.put('resultMsg', '성공');
            rstMap.put('list_payment', resultList);

        }catch(Exception e){
            System.debug(e.getLineNumber());
            System.debug(e.getMessage());
            DataBase.rollback(sp);
            throw new UserDefineException('KOR_IF_HP_027 실행 중 오류: ' + e.getMessage());
        }

        return rstMap;
    }
}