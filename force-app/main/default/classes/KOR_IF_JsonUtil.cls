/*
* @description          : JSON Util Class
* @author               : jonghyun.kim@daeucna.com
* @date                 : 08-07-2025
* VERSION              AUTHOR                DATE          Description
*   1.0        jonghyun.kim@daeucna.com   08/07/2025      Initial Version
*/
public class KOR_IF_JsonUtil {
    public KOR_IF_JsonUtil() {}

    /**
     * @description JSON 문자열을 파싱하여 KOR_IF_ValueObject로 반환한다.
     * @param jsonString 파싱할 JSON데이터
     * @return KOR_IF_ValueObject
     */
    public static KOR_IF_ValueObject getJsonParameter(String jsonString) {
        try{
            KOR_IF_ValueObject vo = new KOR_IF_ValueObject();
            Map<String, Object> data = (Map<String, Object>) JSON.deserializeUntyped(jsonString);

            vo.addMap(data);
            return vo;
        }catch(Exception e){
            System.debug( e.getStackTraceString());
            throw new KOR_IF_BizException(KOR_IF_MessageResource.getMessage(KOR_IF_MessageResource.MSG_INVALID_PARAMETER_ERR, null));
        }
    }

}