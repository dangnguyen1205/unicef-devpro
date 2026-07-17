/*
* @description          : Donor Lookup
* @author               : kdw0737@daeucna.com
* @date                 : 08-12-2025
* VERSION              AUTHOR                DATE          Description
*   1.0         kdw0737@daeucna.com     08/12/2025      Initial Version
*/
public with sharing class KOR_IF_HP_001 implements KOR_IF_UserInterface{

    public KOR_IF_HP_001() {}

    public class UserDefineException extends Exception {}

    public Map<String, Object> execute(KOR_IF_ValueObject inputVo, List<String> logger) {
        Map<String, Object> rstMap = new Map<String, Object>(); // result
        KOR_IF_ValueRow vo = inputVo.getValueRow(0);

        try{
            // 1. request parameter
            String webId = KOR_IF_MetaDataHelper.getString2Object(vo.get('web_id'));
            String memberName = KOR_IF_MetaDataHelper.getString2Object(vo.get('member_name'));
            String registrationNo = KOR_IF_MetaDataHelper.getString2Object(vo.get('registration_no'));
            Date birthDate = KOR_IF_MetaDataHelper.getDate2String(KOR_IF_MetaDataHelper.getString2Object(vo.get('birthdate')));
            String mobilePhone = KOR_IF_MetaDataHelper.getString2Object(vo.get('mobile_phone'));
            String email = KOR_IF_MetaDataHelper.getString2Object(vo.get('email'));

            /**
             * 2. Donor Lookup
             * ---------------------------------------------------------------------------------------------------------
             * Using the web member information received from the website, query the matching donor information in the CRM 
             * and return the top match based on priority criteria.
             * Matching criteria are as follows:
             * ① Name + National ID Number (Priority 1 match)
             * ② Name + Birthdate + Email (Priority 2 match)
             * ③ Name + Birthdate + Phone Number (Priority 3 match)
             * ---------------------------------------------------------------------------------------------------------
             * If multiple results are found based on these criteria, the handling direction needs to be discussed.
             * Option A: Return a single record based on additional conditions (e.g., return the oldest record based on creation date)
             * Option B: Return a list of the matching donor information
             */

             // TODO : 인터페이스 정의서 미완성으로 인해 조회 결과가 여러 건일 경우 우선 A안으로 임시 구현 

             List<Contact> donorList;
             
             // 1st : Name + National ID
             if(!String.isBlank(registrationNo)){
                donorList = [
                    SELECT KOR_Web_Id__c, sescore__Supporter_Id__c, LastName
                    FROM Contact
                    WHERE LastName = :memberName AND KOR_Resident_Registration_Number__c = :registrationNo
                    ORDER BY CreatedDate ASC
                    LIMIT 1
                ];

                if(!donorList.isEmpty()){
                    System.debug('1순위 후원자 조회');
                    Contact donor = donorList[0];
                    
                    rstMap.put('web_id', donor.KOR_Web_Id__c);
                    rstMap.put('donor_id', donor.sescore__Supporter_Id__c);
                    rstMap.put('member_name', donor.LastName);
                    rstMap.put('resultCode', '00');
                    rstMap.put('resultMsg', '성공적으로 처리되었습니다.');
                    
                    return rstMap;
                }
             }

             // 2nd : Name + Birthdate + Email
             donorList = [
                SELECT KOR_Web_Id__c, sescore__Supporter_Id__c, LastName
                FROM Contact
                WHERE LastName = :memberName AND Birthdate = :birthDate AND Email = :email
                ORDER BY CreatedDate ASC
                LIMIT 1
             ];

             if(!donorList.isEmpty()){
                System.debug('2순위 사용자 조회');
                Contact donor = donorList[0];

                rstMap.put('web_id', donor.KOR_Web_Id__c);
                rstMap.put('donor_id', donor.sescore__Supporter_Id__c);
                rstMap.put('member_name', donor.LastName);
                rstMap.put('resultCode', '00');
                rstMap.put('resultMsg', '성공적으로 처리되었습니다.');

                return rstMap;
             }

             // 3rd : Name + Birthdate + Phone Number
             donorList = [
                SELECT KOR_Web_Id__c, sescore__Supporter_Id__c, LastName
                FROM Contact
                WHERE LastName = :memberName AND Birthdate = :birthDate AND MobilePhone = :mobilePhone
                ORDER BY CreatedDate ASC
                LIMIT 1
             ];

             if(!donorList.isEmpty()){
                System.debug('3순위 사용자 조회');
                Contact donor = donorList[0];

                rstMap.put('web_id', donor.KOR_Web_Id__c);
                rstMap.put('donor_id', donor.sescore__Supporter_Id__c);
                rstMap.put('member_name', donor.LastName);
                rstMap.put('resultCode', '00');
                rstMap.put('resultMsg', '성공적으로 처리되었습니다.');

                return rstMap;
             }

             // no result return fail
             rstMap.put('web_id', webId);
             rstMap.put('donor_id', null);
             rstMap.put('member_name', null);
             rstMap.put('resultCode', '01');
             rstMap.put('resultMsg', '일치하는 후원자 정보를 찾을 수 없습니다.');

             return rstMap;

        }catch(Exception e){
            System.debug(e.getMessage());
            throw new UserDefineException('KOR_IF_HP_001 실행 중 오류: ' + e.getMessage());
        }
    }
}