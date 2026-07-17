/*
* @description          : update pledge amount
* @author               : kdw0737@daeucna.com
* @date                 : 08-26-2025
* VERSION              AUTHOR                DATE          Description
*   1.0         kdw0737@daeucna.com     08/26/2025      Initial Version
*/
public with sharing class KOR_IF_HP_013 implements KOR_IF_UserInterface {

    public KOR_IF_HP_013() {}

    public class UserDefineException extends Exception {}

    public Map<String, Object> execute(KOR_IF_ValueObject inputVo, List<String> logger) {
        Map<String, Object> rstMap = new Map<String, Object>(); // result
        KOR_IF_ValueRow vo = inputVo.getValueRow(0);
        
        Savepoint sp = Database.setSavepoint(); // set savepoint
        
        try {
            String pledgeId = KOR_IF_MetaDataHelper.getString2Object(vo.get('pledge_id'));
            Double newAmount = KOR_IF_MetaDataHelper.getDouble2String(KOR_IF_MetaDataHelper.getString2Object(vo.get('new_amount')));

            if(String.isBlank(pledgeId) || newAmount == null){
                throw new KOR_IF_BIZEXCEPTION('필수 파라미터가 누락되었습니다.');
            }

            List<npe03__Recurring_Donation__c> pledge = [
                SELECT npe03__Amount__c
                FROM npe03__Recurring_Donation__c
                WHERE KOR_Pledge_Id__c = :pledgeId
            ];

            if(pledge.size() == 1) {
                pledge[0].npe03__Amount__c = newAmount;
                update pledge[0];
                rstMap.put('resultCode', '00');
                rstMap.put('resultMsg', '성공');
            }else {
                rstMap.put('resultCode', '01');
                rstMap.put('resultMsg', '일치하는 pledge 정보를 찾을 수 없습니다.');
            }
        } catch (Exception e) {
            System.debug(e.getMessage());
            Database.rollback(sp); // rollback
            throw new UserDefineException('KOR_IF_HP_013 실행 중 오류: ' + e.getMessage());
        }

        return rstMap;
    }
}