/*
* @description          : Retrieves sponsorship and payment information to be displayed in the 'Donation & Payment Info' tab of My Page.
* @author               : kdw0737@daeucna.com
* @date                 : 08-20-2025
* VERSION              AUTHOR                DATE          Description
*   1.0         kdw0737@daeucna.com     08/20/2025      Initial Version
*/
public with sharing class KOR_IF_HP_004 implements KOR_IF_UserInterface {

    public KOR_IF_HP_004(){}

    public class UserDefineException extends Exception {}

    public Map<String, Object> execute(KOR_IF_ValueObject inputVo, List<String> logger) {
        Map<String, Object> rstMap = new Map<String, Object>(); // result
        KOR_IF_ValueRow vo = inputVo.getValueRow(0);
        
        try {
            // 1. request parameter
            String donorId = KOR_IF_MetaDataHelper.getString2Object(vo.get('donor_id'));

            if(String.isBlank(donorID)){
                throw new KOR_IF_BIZEXCEPTION('필수 파라미터가 누락되었습니다.');
            }

            // 2. Pledge, Mandate Lookup
            List<sescore__Mandate__c> mandateList = [
                SELECT Id,
                       sescore__Payment_Method__c,
                       KOR_Account_Card_Number__c,
                       KOR_Bank_Card_Holder_Name__c,
                       KOR_Bank_Card_Name__r.Name,
                       sescore__Contact__r.Birthdate,
                       KOR_Card_Expiry__c,
                       (SELECT Id,
                               KOR_Pledge_Id__c,
                               KOR_Sponsorship_Type__r.KOR_Code__c,
                               npsp__Day_of_Month__c,
                               npsp__PaymentMethod__c,
                               npe03__Amount__c
                        FROM sescore__Pledges__r)
                FROM sescore__Mandate__c
                WHERE sescore__Contact__r.sescore__Supporter_Id__c = :donorId
            ];

            // 3. result mapping
            List<Map<String,Object>> list_pledge = new List<Map<String,Object>>();
            List<Map<String,Object>> list_mandate = new List<Map<String,Object>>();

            if (!mandateList.isEmpty()) {
                for (sescore__Mandate__c mandate : mandateList) {
                    Map<String, Object> mandateMap = new Map<String, Object>();
                    mandateMap.put('record_id', mandate.Id ?? '');
                    mandateMap.put('payment_type', mandate.sescore__Payment_Method__c ?? '');
                    mandateMap.put('payment_number', mandate.KOR_Account_Card_Number__c ?? '');
                    mandateMap.put('holder_name', mandate.KOR_Bank_Card_Holder_Name__c ?? '');
                    mandateMap.put('company_name', mandate.KOR_Bank_Card_Name__r != null ? mandate.KOR_Bank_Card_Name__r.Name : null);
                    mandateMap.put('birthdate', mandate.sescore__Contact__r != null ? mandate.sescore__Contact__r.Birthdate : null);
                    mandateMap.put('card_expiry', mandate.KOR_Card_Expiry__c ?? '');

                    list_mandate.add(mandateMap);

                    if (mandate.sescore__Pledges__r != null && !mandate.sescore__Pledges__r.isEmpty()) {
                        for (npe03__Recurring_Donation__c pledge : mandate.sescore__Pledges__r) {
                            Map<String, Object> pledgeMap = new Map<String, Object>();
                            pledgeMap.put('record_id', pledge.Id ?? '');
                            pledgeMap.put('pledge_id', pledge.KOR_Pledge_Id__c ?? '');
                            pledgeMap.put('sponsorship_type', pledge.KOR_Sponsorship_Type__r != null ? pledge.KOR_Sponsorship_Type__r.KOR_Code__c : null);
                            pledgeMap.put('day_of_month', String.valueOf(pledge.npsp__Day_of_Month__c) ?? '');
                            pledgeMap.put('payment_method', pledge.npsp__PaymentMethod__c ?? '');
                            pledgeMap.put('amount', String.valueOf(pledge.npe03__Amount__c) ?? '');

                            list_pledge.add(pledgeMap);
                        }
                    }
                }
                rstMap.put('list_pledge', list_pledge);
                rstMap.put('list_mandate', list_mandate);
                rstMap.put('resultCode', '00');
                rstMap.put('resultMsg', '성공');
            } else {
                rstMap.put('resultCode', '01');
                rstMap.put('resultMsg', '일치하는 후원자 정보를 찾을 수 없습니다.');
            }

        } catch (Exception e) {
            System.debug(e.getMessage());
            throw new UserDefineException('KOR_IF_HP_004 실행 중 오류: ' + e.getMessage());
        }

        return rstMap;
    }
}