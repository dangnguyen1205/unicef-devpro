/*
* @description          : Query donation history displayed in My Page with conditions
* @author               : kdw0737@daeucna.com
* @date                 : 08-26-2025
* VERSION              AUTHOR                DATE          Description
*   1.0         kdw0737@daeucna.com     08/26/2025      Initial Version
*/
public with sharing class KOR_IF_HP_003 implements KOR_IF_UserInterface {

    public KOR_IF_HP_003() {}

    public class UserDefineException extends Exception {}

    public Map<String, Object> execute(KOR_IF_ValueObject inputVo, List<String> logger) {
        Map<String, Object> resultMap = new Map<String, Object>();
        KOR_IF_ValueRow valueRow = inputVo.getValueRow(0);

        try {
            // 1. request parameter
            String donorId = KOR_IF_MetaDataHelper.getString2Object(valueRow.get('donor_id'));

            if(String.isBlank(donorID)){
                throw new KOR_IF_BIZEXCEPTION('필수 파라미터가 누락되었습니다.');
            }

            String sponsorshipType = KOR_IF_MetaDataHelper.getString2Object(valueRow.get('sponsorship_type'));
            String tempStartDate = KOR_IF_MetaDataHelper.getString2Object(valueRow.get('start_date'));
            String tempEndDate   = KOR_IF_MetaDataHelper.getString2Object(valueRow.get('end_date'));

            Date startDate = String.isBlank(tempStartDate) ? null : Date.valueOf(tempStartDate);
            Date endDate   = String.isBlank(tempEndDate)   ? null : Date.valueOf(tempEndDate);

            // 2. build dynamic query conditions 
            String opportunityWhereClause = '';
            List<String> opportunityConditions = new List<String>();

            if (!String.isBlank(sponsorshipType)) {
                opportunityConditions.add(
                    'KOR_Sponsorship_Type__r.KOR_Code__c = \'' + String.escapeSingleQuotes(sponsorshipType) + '\''
                );
            }
            if (startDate != null) {
                opportunityConditions.add('CloseDate >= :startDate');
            }
            if (endDate != null) {
                opportunityConditions.add('CloseDate <= :endDate');
            }
            if (!opportunityConditions.isEmpty()) {
                opportunityWhereClause = ' WHERE ' + String.join(opportunityConditions, ' AND ');
            }

            // 3. final query 
            String contactDonationQuery = 
                'SELECT sescore__Supporter_Id__c,' +
                       'KOR_Web_Id__c,' +
                       'npo02__FirstCloseDate__c,' +
                       'KOR_Total_Amount_Of_Donation__c,' +
                       '(SELECT Id,' +
                               'sescore__Donation_Id__c,' +
                               'CloseDate,' +
                               'Amount,' +
                               'RecordType.DeveloperName,' +
                               'KOR_Sponsorship_Type__r.KOR_Code__c,' +
                               'sescore__Payment_Method__c,' +
                               'StageName,' +
                               'KOR_Commemorate_Story__c,' +
                               'KOR_Commemorate_Date__c' +
                        ' FROM Opportunities' + opportunityWhereClause + ')' +
                ' FROM Contact' +
                ' WHERE sescore__Supporter_Id__c = \'' + String.escapeSingleQuotes(donorId) + '\'';

            // 4. Execute query
            List<Contact> donationHistoryList = Database.query(contactDonationQuery);

            // 5. result mapping
            if (!donationHistoryList.isEmpty()) {
                Contact donor = donationHistoryList[0];
            
                Map<String, Object> infoDonor = new Map<String, Object>{
                    'donor_id' => donor.sescore__Supporter_Id__c ?? '',
                    'web_id' => donor.KOR_Web_Id__c ?? '',
                    'first_donation_date' => String.valueOf(donor.npo02__FirstCloseDate__c) ?? '',
                    'total_amount' => String.valueOf(donor.KOR_Total_Amount_Of_Donation__c) ?? ''
                };
                resultMap.put('info_donor', infoDonor);
            
                Set<Id> giftOpportunityIds = new Set<Id>();
                for (Opportunity opportunity : donor.Opportunities) {
                    if (opportunity.KOR_Sponsorship_Type__r != null 
                        && opportunity.KOR_Sponsorship_Type__r.KOR_Code__c == 'D302') {
                        giftOpportunityIds.add(opportunity.Id);
                    }
                }
            
                Map<Id, List<KOR_Inspired_Gift_Order__c>> opportunityIdToGift = new Map<Id, List<KOR_Inspired_Gift_Order__c>>();
                if (!giftOpportunityIds.isEmpty()) {
                    for (KOR_Inspired_Gift_Order__c gift : [
                        SELECT KOR_Gift__c, KOR_Product__r.Name, KOR_Quantity__c, KOR_Total_Amount__c
                        FROM KOR_Inspired_Gift_Order__c
                        WHERE KOR_Gift__c IN :giftOpportunityIds
                    ]) {
                        if (!opportunityIdToGift.containsKey(gift.KOR_Gift__c)) {
                            opportunityIdToGift.put(gift.KOR_Gift__c, new List<KOR_Inspired_Gift_Order__c>());
                        }
                        opportunityIdToGift.get(gift.KOR_Gift__c).add(gift);
                    }
                }
            
                List<Map<String, Object>> donationList = new List<Map<String, Object>>();
                for (Opportunity opportunity : donor.Opportunities) {
                    Map<String, Object> opportunityMap = new Map<String, Object>{
                        'donation_id' => opportunity.sescore__Donation_Id__c ?? '',
                        'close_date' => String.valueOf(opportunity.CloseDate) ?? '',
                        'amount' => String.valueOf(opportunity.Amount) ?? '',
                        'record_type' => opportunity.RecordType.DeveloperName ?? '', 
                        'sponsorship_type' => opportunity.KOR_Sponsorship_Type__r != null 
                                                ? opportunity.KOR_Sponsorship_Type__r.KOR_Code__c 
                                                : null,
                        'payment_type' => opportunity.sescore__Payment_Method__c ?? '',
                        'stage_name' => opportunity.StageName ?? '',
                        'commemorate_story' => String.valueOf(opportunity.KOR_Commemorate_Story__c) ?? '',
                        'commemorate_date' => String.valueOf(opportunity.KOR_Commemorate_Date__c) ?? ''
                    };
                
                    List<Map<String, Object>> inspireGiftList = new List<Map<String, Object>>();
                    if (opportunityIdToGift.containsKey(opportunity.Id)) {
                        for (KOR_Inspired_Gift_Order__c gift : opportunityIdToGift.get(opportunity.Id)) {
                            inspireGiftList.add(new Map<String, Object>{
                                'product_name' => gift.KOR_Product__r.Name ?? '',
                                'quantity' => String.valueOf(gift.KOR_Quantity__c) ?? '',
                                'amount' => String.valueOf(gift.KOR_Total_Amount__c) ?? ''
                            });
                        }
                    }
                    opportunityMap.put('list_inspire_gift', inspireGiftList);
                
                    donationList.add(opportunityMap);
                }
            
                resultMap.put('list_donation', donationList);
                resultMap.put('resultCode', '00');
                resultMap.put('resultMsg', '성공');
            } else {
                resultMap.put('resultCode', '01');
                resultMap.put('resultMsg', '일치하는 후원자 정보를 찾을 수 없습니다. ');
            }
        } catch (Exception e) {
            System.debug(e.getMessage());
            throw new UserDefineException('KOR_IF_HP_003 실행 중 오류: ' + e.getMessage());
        }

        return resultMap;
    }
}