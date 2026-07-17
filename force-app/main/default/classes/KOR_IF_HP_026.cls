/*
* @description          : Retrieve donor card news output information.
* @author               : kdw0737@daeucna.com
* @date                 : 08-20-2025
* VERSION              AUTHOR                DATE          Description
*   1.0         kdw0737@daeucna.com     08/20/2025      Initial Version
*/
public with sharing class KOR_IF_HP_026 implements KOR_IF_UserInterface {

    public KOR_IF_HP_026() {}

    public class UserDefineException extends Exception {}

    public Map<String, Object> execute(KOR_IF_ValueObject inputVo, List<String> logger) {
        Map<String, Object> rstMap = new Map<String, Object>(); // result
        KOR_IF_ValueRow vo = inputVo.getValueRow(0);
        
        try {
            // 1. request parameter
            String donorId = KOR_IF_MetaDataHelper.getString2Object(vo.get('donor_id'));

            // 2. contact lookup
            List<Contact> donorInfoList = [
                SELECT sescore__Supporter_Id__c,
                       LastName,
                       npo02__FirstCloseDate__c
                FROM Contact
                WHERE sescore__Supporter_Id__c = :donorId
            ];

            // 3. result mapping
            if(!donorInfoList.isEmpty() && donorInfoList.size() == 1){
                Contact donor = donorInfoList[0];

                rstMap.put('donor_id', donor.sescore__Supporter_Id__c);
                rstMap.put('donor_name', donor.LastName);
                rstMap.put('first_donation_date', String.valueOf(donor.npo02__FirstCloseDate__c));
                rstMap.put('resultMsg', '성공');
                rstMap.put('resultCode', '00');
            } else {
              rstMap.put('resultCode', '01');
              rstMap.put('resultMsg', '일치하는 후원자 정보를 찾을 수 없습니다.');  
            }
        } catch (Exception e) {
            System.debug(e.getMessage());
            throw new UserDefineException('KOR_IF_HP_026 실행 중 오류: ' + e.getMessage());
        }

        return rstMap;
    }
}