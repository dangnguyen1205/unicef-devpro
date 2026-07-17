/*
* @description          : Retrieve donor card news output information.
* @author               : kiyul.kim@daeucna.com
* @date                 : 08-27-2025
* VERSION              AUTHOR                DATE          Description
*   1.0         kiyul.kim@daeucna.com     08/27/2025      Initial Version
*/
public with sharing class KOR_IF_F2F_004 implements KOR_IF_UserInterface {
    public KOR_IF_F2F_004() {}

    public class UserDefineException extends Exception {}

    public Map<String, Object> execute(KOR_IF_ValueObject inputVo, List<String> logger) {
        Map<String, Object> rstMap = new Map<String, Object>(); // result
        KOR_IF_ValueRow vo = inputVo.getValueRow(0);

        SavePoint sp    = DataBase.setSavePoint();

        try {
            String tempPledgeId = KOR_IF_MetaDataHelper.getString2Object(vo.get('temp_pledge_id'));
            String description = KOR_IF_MetaDataHelper.getString2Object(vo.get('description'));

            if(String.isBlank(tempPledgeId) || String.isBlank(description)){
                throw new KOR_IF_BIZEXCEPTION('필수 파라미터가 누락되었습니다.');
            }

            KOR_Temp_Pledge__c korTempPledge = [
                SELECT Id,KOR_Description__c 
                FROM KOR_Temp_Pledge__c 
                WHERE Id =: tempPledgeId
            ];
            korTempPledge.KOR_Description__c = description;

            update korTempPledge;

            rstMap.put('resultCode', '00');
            rstMap.put('resultMessage', 'success');

            
        } catch (Exception e) {
            System.debug(e.getLineNumber());
            System.debug(e.getMessage());
            DataBase.rollback(sp);
            throw e;
        }
        return rstMap;
    }
}