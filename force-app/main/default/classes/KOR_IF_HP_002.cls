/*
* @description          : Retrieves the output information displayed in the 'Main' tab of My Page.
* @author               : kdw0737@daeucna.com
* @date                 : 08-18-2025
* VERSION              AUTHOR                DATE          Description
*   1.0         kdw0737@daeucna.com     08/18/2025      Initial Version
*/
public with sharing class KOR_IF_HP_002 implements KOR_IF_UserInterface {

    public KOR_IF_HP_002() {}

    public class UserDefineException extends Exception {}

    // TODO : TO-BE에서는 다중 결제수단을 허용하는데, Dual Pledge인 경우 좌측 상단 '약정일'과 '약정금액' 반환 기준 값은 어떻게 되는지? 

    public Map<String, Object> execute(KOR_IF_ValueObject inputVo, List<String> logger) {

        Map<String, Object> rstMap = new Map<String, Object>(); // result
        KOR_IF_ValueRow vo = inputVo.getValueRow(0); 
        
        try {
            // 1. request parameter
            String donorID = KOR_IF_MetaDataHelper.getString2Object(vo.get('donor_id'));                
            
            if(String.isBlank(donorID)){
                throw new KOR_IF_BIZEXCEPTION('필수 파라미터가 누락되었습니다.');
            }

            // 2. opportunity, contact, pledge lookup
            List<Contact> donorInfoList = [
                SELECT KOR_Web_Id__c,
                       sescore__Supporter_Id__c,
                       LastName,
                       KOR_Total_Amount_Of_Donation__c,
                       (SELECT CloseDate, Amount, StageName,
                               npe03__Recurring_Donation__r.npsp__Day_of_Month__c,
                               npe03__Recurring_Donation__r.npe03__Amount__c
                        FROM Opportunities)
                FROM Contact
                WHERE sescore__Supporter_Id__c = :donorId
                LIMIT 1
            ];

            // 3. result mapping
            Map<String, Object> infoDonor = new Map<String, Object>();                          
            Map<String, Object> infoPledge = new Map<String, Object>();                         
            List<Map<String, Object>> infoPledgeDonations = new List<Map<String, Object>>();

            if (!donorInfoList.isEmpty()) {
                Contact donor = donorInfoList[0];

                infoDonor.put('web_id', donor.KOR_Web_Id__c ?? '');
                infoDonor.put('donor_id', donor.sescore__Supporter_Id__c ?? '');
                infoDonor.put('donor_name', donor.LastName ?? '');
                infoDonor.put('total_amount', String.valueOf(donor.KOR_Total_Amount_Of_Donation__c) ?? '');

                if (!donor.Opportunities.isEmpty()) {
                    Opportunity opportunity = donor.Opportunities[0];
                    if (opportunity.npe03__Recurring_Donation__r != null) {
                        infoPledge.put('pledge_date', String.valueOf(opportunity.npe03__Recurring_Donation__r.npsp__Day_of_Month__c) ?? '');
                        infoPledge.put('pledge_amount', String.valueOf(opportunity.npe03__Recurring_Donation__r.npe03__Amount__c) ?? '');
                    }
                }

                for (Opportunity opportunity : donor.Opportunities) {
                    Map<String, Object> opportunityMap = new Map<String, Object>();
                    opportunityMap.put('opportunity_date', String.valueOf(opportunity.CloseDate) ?? '');
                    opportunityMap.put('amount', String.valueOf(opportunity.Amount) ?? '');
                    opportunityMap.put('stage_name', opportunity.StageName ?? '');
                    infoPledgeDonations.add(opportunityMap);
                }
                
                rstMap.put('info_donor', infoDonor);
                rstMap.put('info_pledge', infoPledge);
                rstMap.put('list_pledge_donation', infoPledgeDonations);
                rstMap.put('resultCode', '00');
                rstMap.put('resultMsg', '성공');
            }else{
                rstMap.put('resultCode', '01');
                rstMap.put('resultMsg', '일치하는 후원자 정보를 찾을 수 없습니다.');
            }
        } catch (Exception e) {
            System.debug(e.getMessage());
            throw new UserDefineException('KOR_IF_HP_002 실행 중 오류: ' + e.getMessage());
        }

        return rstMap;
    }
}