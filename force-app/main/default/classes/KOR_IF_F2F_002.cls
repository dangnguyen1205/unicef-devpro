/*
* @description          : Retrieve donor card news output information.
* @author               : kiyul.kim@daeucna.com
* @date                 : 08-27-2025
* VERSION              AUTHOR                DATE          Description
*   1.0         kiyul.kim@daeucna.com     08/27/2025      Initial Version
*/
public with sharing class KOR_IF_F2F_002 implements KOR_IF_UserInterface{
    public KOR_IF_F2F_002() {}
        
    public class UserDefineException extends Exception {}
    
    public Map<String, Object> execute(KOR_IF_ValueObject inputVo, List<String> logger) {
        Map<String, Object> rstMap = new Map<String, Object>(); // result
        KOR_IF_ValueRow vo = inputVo.getValueRow(0);

        try {
            List<Map<String,String>> rstList = new List<Map<String,String>>();

            String codeType = KOR_IF_MetaDataHelper.getString2Object(vo.get('code_type'));

            if(String.isBlank(codeType)){
                throw new KOR_IF_BIZEXCEPTION('필수 파라미터가 누락되었습니다.');
            }

            List<KOR_Common_Code__c> codeList = [
                SELECT Id,Name,KOR_Code__c
                FROM KOR_Common_Code__c
                WHERE KOR_Type__c = :codeType
            ];

            if(codeList.size() == 0) {
                rstMap.put('resultCode','01');
                rstMap.put('resultMessage','조회된 코드가 없습니다.');
                return rstMap;
            }
            
            for(KOR_Common_Code__c code : codeList) {
                Map<String,String> rstMap2 = new Map<String,String>();
                rstMap2.put('record_id', String.valueOf(code.Id));
                rstMap2.put('code_label', String.valueOf(code.Name));
                rstMap2.put('code_value', String.valueOf(code.KOR_Code__c));
                rstList.add(rstMap2);
            }

            rstMap.put('results', rstList);
            rstMap.put('resultCode','00');
            rstMap.put('resultMessage','success');
        } catch (Exception e) {
            System.debug(e.getMessage());
            throw new UserDefineException('KOR_IF_F2F_002 실행 중 오류: ' + e.getMessage());
        }

        return rstMap;
    }
}