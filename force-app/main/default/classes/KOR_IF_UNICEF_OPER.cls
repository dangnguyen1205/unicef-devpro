/*
* @description Unicef Interfeac Class
* @author jonghyun.kim@daeucna.com
* @date 07/07/2020
* VERSION              AUTHOR                DATE          Description
*   1.0        jonghyun.kim@daeucna.com   07/07/2020      Initial Version
*   1.1        jamespark@daeucna.com      06/02/2024      Comment
*/

@RestResource(urlMapping='/UNICEF/interface')
global with sharing class KOR_IF_UNICEF_OPER {
    public KOR_IF_UNICEF_OPER() {}

    @HttpPost
    global static void doPost() {
        String strCode = '0'; // 0:성공, 1:실패, 2:No data
        String strMessage = '';

        RestRequest request = RestContext.request;
        String reqBody_json = request.requestBody.toString();
        String responseBody = null;

        String targetClass = '';
        String runClass = '';

        // 마스터정보 추출
        KOR_INTERFACE_SERVICE_MASTER__C ifmaster = null;
        Map<String, Object> reponseObj = new Map<String, Object>(); // 응답 데이터정보
        Map<String, Object> returnObj  = new Map<String, Object>(); // 최종 응답정보
        
        Integer  reqCount = 0; // 요청건수
        Integer  resCount = 0; // 응답건수
        Datetime reqTime  = Datetime.now();
        Datetime resTime  = null;
        KOR_IF_ValueObject inputVo = null; // JSON 요청 파라미터를 담을 VO 변수(Map<String, Object>)
        String   interface_id = null; // 인터페이스 아이디
        
        // Boolean  queryDebug    = false; // 쿼리 디버그 여부(true인 경우, 응답시 수행된 쿼리를 리턴함) (유니세프 미사용)
        List<String> queryList = null;  // 쿼리 디버그 문자열 담을 변수
        Boolean logInfo = false; // Interface_Service_Log__c의 레코드 아이디 및 Name을 응답받을 지 여부를 결정(true인 경우, Log 아이디값을 함께 리턴)(박성현, 2023-07-07 추가)
        String transaction_no = null; // 트랜잭션 번호

        //main process
        try{
            //Exception1.요청 파라미터가 없을 때 예외 처리
            if(reqBody_json == null || reqBody_json == ''){
                strMessage = KOR_IF_MessageResource.getMessage(KOR_IF_MessageResource.MSG_NOT_FOUND_PARAMETER_ERR, null);
                throw new KOR_IF_BizException(strMessage); // '요청 파라미터를 찾을 수 없습니다.''
            }

            //1. 인터페이스 마스터 정보 조회
            inputVo = KOR_IF_JsonUtil.getJsonParameter(reqBody_json);
            interface_id = inputVo.getString('Interface_id');
            List<KOR_INTERFACE_SERVICE_MASTER__C> interfaceList = [
                SELECT ID
                    ,KOR_INTERFACE_ID__C
                    ,KOR_IN_OUT_TYPE__C
                    ,KOR_HTTP_METHOD_TYPE__C
                    ,KOR_MASTER_TABLE__C
                    ,KOR_PROTOCOL_TYPE__C
                    ,KOR_RESPONSE_DATA_FORMAT_TYPE__C
                    ,KOR_REQUEST_DATA_FORMAT_TYPE__C
                    ,KOR_RECORD_NAME__C
                    ,KOR_RUN_CLASS__C
                    ,KOR_LOG_TYPE__C
                    ,KOR_Dml_Log_Type__c
                FROM KOR_INTERFACE_SERVICE_MASTER__C
                WHERE KOR_INTERFACE_ID__C = : interface_id
                LIMIT 1
            ];

            //Exception2.인터페이스 마스터 정보가 없을 때 예외 처리
            if (interfaceList.isEmpty()) {
                //'지정되지 않은 인터페이스ID입니다. 인터페이스ID 확인 후 다시 시도해주세요.';
                strMessage = KOR_IF_MessageResource.getMessage(KOR_IF_MessageResource.MSG_NOT_FOUND_IF_ID_ERR, null);
                throw new KOR_IF_BizException(strMessage);
            } 


            ifmaster = interfaceList[0];
            targetClass = ifmaster.KOR_RUN_CLASS__C;
            runClass = (targetClass != null && !targetClass.startsWith('KOR')) ? 'KOR_' + targetClass : null;
            

            System.debug('interface ID >>' + interface_id);
            System.debug('excute Class >>' + runClass);
            
            //Exception3.RunClass가 존재하지 않을 경우
            if(runClass == null){
                //'인터페이스 설정정보를 찾을 수 없습니다. 개발사에 문의바랍니다.';
                strMessage = KOR_IF_MessageResource.getMessage(KOR_IF_MessageResource.MSG_NOT_FOUND_CONFIG_ERR, null);
                throw new KOR_IF_BizException(strMessage);
            }

            //2.인터페이스 클래스 수행
            Type userCls = Type.forName(runClass); //-> 문자열로 전달된 클래스 이름을 찾아서 Type 객체로 반환.
            KOR_IF_UserInterface inf = (KOR_IF_UserInterface) userCls.newInstance();
            reponseObj = inf.execute(inputVo, new List<String>());

            if(reponseObj.size() == 0 && strCode == '0') {
                strCode = '2';
                strMessage = '';
            }

            //3.(선택사항)로그 작업
            //DEBUG 또는 ERROR로 지정할 때만 로그 작업 수행
        }catch (DmlException de) {
            strCode = '1';
            strMessage = 'DML 오류 발생: ' + de.getMessage();
            reponseObj.put('resultMsg', strMessage);
            reponseObj.put('resultCode', '-1');

            System.debug('DML 오류 발생: ' + de.getMessage());
            System.debug(de.getStackTraceString());
        }
        catch(Exception e) {
            System.debug('catch 수행');
            strCode = '1';
            strMessage = e.getMessage();
            reponseObj.put('resultMsg',strMessage);
            reponseObj.put('resultCode','-1');

            System.debug(e.getStackTraceString());
            System.debug(e.getTypeName());
        }
        System.debug('targetClass 확인..' + targetClass);
        //로그 작업 

        if(targetClass != null && targetClass != ''){
            Boolean islog = (ifmaster.KOR_LOG_TYPE__C == 'DEBUG' || (ifmaster.KOR_LOG_TYPE__C =='ERROR' && strCode == '1')) ? true : false; 
            if(islog){
                try{
                    resTime = Datetime.now();
                    Long dt1Long = reqTime.getTime();
                    Long dt2Long = resTime.getTime();
                    Long seconds = dt2Long - dt1Long;
        
                    String dmlLogType = String.isNotBlank(ifmaster.KOR_Dml_Log_Type__c) 
                                        ? ifmaster.KOR_Dml_Log_Type__c 
                                        : 'SELECT'; //기본값 SELECT

                    Map<String, String> typeMap = new Map<String, String>{
                        'SELECT' => 'select',
                        'INSERT' => 'insert',
                        'UPDATE' => 'update',
                        'UPSERT' => 'upsert',
                        'DELETE' => 'delete',
                        '0'      => 'success',
                        '1'      => 'fail',
                        '2'      => 'no data'
                    };

                    String methodType = typeMap.containsKey(dmlLogType) ? typeMap.get(dmlLogType) : 'select';
                    String resultType = typeMap.containsKey(strCode) ? typeMap.get(strCode) : '처리 불가';

                    // //Map<String, Object> resultMap = (Map<String, Object>) returnObj.get('result');
                    String reqCountStr = '0';//KOR_IF_MetaDataHelper.getString2Object(resultMap.get('reqCount'));
                    String resCountStr = '0';//KOR_IF_MetaDataHelper.getString2Object(resultMap.get('resCount'));
                    String response_json = JSON.serialize(returnObj);
                    if (!String.isEmpty(reqCountStr)) {
                        reqCount = Integer.valueOf(reqCountStr);
                    } // 값이 없으면 기본값 0

                    if (!String.isEmpty(resCountStr)) {
                        resCount = Integer.valueOf(resCountStr);
                    } // 값이 없으면 기본값 0

                    /* 
                        [type info]
                        1.Long Text Area(131072)
                            1-1.KOR_INTERFACE_SERVICE_LOG__C.Request_Parameters__c
                    */
                    KOR_INTERFACE_SERVICE_LOG__C logObj = new KOR_INTERFACE_SERVICE_LOG__C();
                    
                    logObj.KOR_Interface_Service_Master__c      = ifmaster.ID;
                    logObj.KOR_Request_Type__c                  = ifmaster.KOR_IN_OUT_TYPE__C;
                    logObj.KOR_Work_Type__c                     = methodType;
                    logObj.KOR_Request_Count__c                 = reqCount;
                    logObj.KOR_Response_Count__c                = resCount;
                    logObj.KOR_Request_Date__c                  = reqTime;
                    logObj.KOR_Response_Date__c                 = resTime;
                    logObj.KOR_Run_Time__c                      = seconds;
                    logObj.KOR_Run_Result__c                    = resultType;
                    logObj.KOR_Request_Parameters__c            = reqBody_json != null && reqBody_json.length() > 130000 ? reqBody_json.substring(0, 130000) : reqBody_json;
                    logObj.KOR_Response_Parameters__c           = response_json <> null && response_json.length() > 130000 ? response_json.substring(0, 130000) : response_json;
                    logObj.KOR_Error_Messages__c                = strMessage;
                    logObj.KOR_Interface_id__c                  = interface_id;
                    
                    insert logObj;
                }catch(Exception e){
                    //'요청하신 데이터를 저장하는데 실패했습니다. 개발사에 문의바랍니다.';
                    strMessage = KOR_IF_MessageResource.getMessage(KOR_IF_MessageResource.MSG_FIAL_INSERT_ERR, null);
                    reponseObj.put('resultMsg',strMessage);
                }
            }
        }
        
        returnObj = reponseObj;

        if (!System.Test.isRunningTest()) {
            //최종 응답 처리
            RestContext.response.addHeader('Content-Type', 'application/json');
            RestContext.response.responseBody = Blob.valueOf(JSON.serialize(returnObj));
        } else if (System.Test.isRunningTest()) {
            System.debug('Testing...');
        }
    }
}