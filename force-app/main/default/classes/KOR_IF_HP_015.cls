/*
* @description          : Retrieve the list of retroactive donations.
* @author               : kdw0737@daeucna.com
* @date                 : 08-20-2025
* VERSION              AUTHOR                DATE          Description
*   1.0         kdw0737@daeucna.com     08/20/2025      Initial Version
*/
public with sharing class KOR_IF_HP_015 implements KOR_IF_UserInterface {

    public KOR_IF_HP_015() {}

    public class UserDefineException extends Exception {}

    public Map<String, Object> execute(KOR_IF_ValueObject inputVo, List<String> logger) {
        Map<String, Object> rstMap = new Map<String, Object>(); // result
        KOR_IF_ValueRow vo = inputVo.getValueRow(0);

        try {
            // 1. request parameter
            String donorId = KOR_IF_MetaDataHelper.getString2Object(vo.get('donor_id'));
            String donorName = KOR_IF_MetaDataHelper.getString2Object(vo.get('donor_name'));
            String mobilePhone = KOR_IF_MetaDataHelper.getString2Object(vo.get('mobile_phone'));

            if(String.isBlank(donorId) || String.isBlank(donorName) || String.isBlank(mobilePhone)) {
                throw new KOR_IF_BIZEXCEPTION('필수 파라미터가 누락되었습니다.');
            }

            // 2. contact and opportunity lookup
            List<Contact> donorAndDonationList = [
                SELECT sescore__Supporter_Id__c,
                       LastName,
                       npo02__FirstCloseDate__c,
                       KOR_Total_Amount_Of_Donation__c,
                       (SELECT npe03__Recurring_Donation__r.KOR_Pledge_Id__c,
                               KOR_Donation_Id__c,
                               CloseDate,
                               KOR_Sponsorship_Type__r.Name,
                               Amount,
                               sescore__Payment_Method__c,
                               StageName
                        FROM Opportunities)
                FROM Contact
                WHERE sescore__Supporter_Id__c = :donorId
                      AND LastName = :donorName
                      AND MobilePhone = :mobilePhone
            ];

            // 3. result mapping
            Map<String, Object> infoDonor = new Map<String, Object>();
            List<Map<String, Object>> donationList = new List<Map<String, Object>>(); 

            if (!donorAndDonationList.isEmpty() && donorAndDonationList.size() == 1) {
                Contact donor = donorAndDonationList[0];

                infoDonor.put('donor_id', donor.sescore__Supporter_Id__c ?? '');
                infoDonor.put('donor_name', donor.LastName ?? '');
                infoDonor.put('first_donation_date', String.valueOf(donor.npo02__FirstCloseDate__c) ?? '');
                infoDonor.put('total_amount', String.valueOf(donor.KOR_Total_Amount_Of_Donation__c) ?? '');

                if (donor.Opportunities != null && !donor.Opportunities.isEmpty()) {
                    for (Opportunity opportunity : donor.Opportunities) {
                        Map<String, Object> donationMap = new Map<String, Object>();
                        donationMap.put('pledge_id', opportunity.npe03__Recurring_Donation__r != null 
                                                    ? opportunity.npe03__Recurring_Donation__r.KOR_Pledge_Id__c 
                                                    : null);
                        donationMap.put('donation_id', opportunity.KOR_Donation_Id__c ?? '');
                        donationMap.put('close_date', String.valueOf(opportunity.CloseDate) ?? '');
                        donationMap.put('sponsorship_type', opportunity.KOR_Sponsorship_Type__r != null 
                                                            ? opportunity.KOR_Sponsorship_Type__r.Name 
                                                            : null);
                        donationMap.put('amount', String.valueOf(opportunity.Amount) ?? '');
                        donationMap.put('payment_method', opportunity.sescore__Payment_Method__c ?? '');
                        donationMap.put('stage_name', opportunity.StageName ?? '');

                        donationList.add(donationMap);
                    }
                }

                rstMap.put('info_donor', infoDonor);
                rstMap.put('list_donation', donationList);
                rstMap.put('resultCode', '00'); 
                rstMap.put('resultMsg', '성공');
            } else {
                rstMap.put('resultCode', '01');
                rstMap.put('resultMsg', '일치하는 후원자 정보를 찾을 수 없습니다.');
            }

        } catch (Exception e) {
            System.debug(e.getMessage());
            throw new UserDefineException('KOR_IF_HP_015 실행 중 오류: ' + e.getMessage());
        }

        return rstMap;
    }
}