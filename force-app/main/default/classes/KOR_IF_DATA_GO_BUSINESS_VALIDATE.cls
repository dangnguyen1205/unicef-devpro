/**
 * Created by daeu.10 on 2025-07-14.
 */

public without sharing class KOR_IF_DATA_GO_BUSINESS_VALIDATE {
    private KOR_IF_DATA_GO_BUSINESS_VALIDATE() {}

    private static KOR_IF_DATA_GO_BUSINESS_VALIDATE instance;

    public static KOR_IF_DATA_GO_BUSINESS_VALIDATE getInstance(){
        instance = new KOR_IF_DATA_GO_BUSINESS_VALIDATE();
        return instance;
    }

    private static final String IFID = 'IF_DATA_GO_BUSINESS_VALIDATE';
    private static final String API_KEY = 'pYAcALJVIcJYAw0820hiZE0H4lxEzUkZEMEj746%2FFvtQmgg6peM%2FsN5O2%2FlW3EvoEUuwPxLTHdlL31qLVhvhGA%3D%3D';

    // Request Body
    public class BizValidation_Input {
        public List<String> b_no;

        public BizValidation_Input() {
            b_no = new List<String>();
        }
    }

    // Response Body
    public class Output {
        public String status_code;
        public Integer request_cnt;
        public Integer valid_cnt;
        public List<BizValidationResult> data;
    }

    public class BizValidationResult {
        public String b_no;
        public String b_stt;    // 01: 계속사업자, 02: 휴업자, 03: 폐업자
        public String b_stt_cd; // 01: 계속, 02: 휴업, 03: 폐업
        public String tax_type; // API Result Message. EX) "국세청에 등록되지 않은 사업자등록번호입니다."
    }

    // 실행 메서드
    public Output execute(BizValidation_Input input) {
        return sendRequest(input);
    }

    private Output sendRequest(BizValidation_Input input) {
        Http http = new Http();
        HttpRequest request = new HttpRequest();
        HttpResponse response;

        List<KOR_IF_Master__c> ifMasterList = [
                SELECT KOR_Endpoint__c, KOR_Method__c, KOR_Content_Type__c
                FROM KOR_IF_Master__c
                WHERE Name = :IFID
                LIMIT 1
        ];

        if (ifMasterList.isEmpty()) {
            throw new CalloutException('API 호출 실패: KOR_IF_Master__c 레코드를 찾을 수 없습니다. Name = ' + IFID);
        }

        KOR_IF_Master__c ifMaster = ifMasterList[0];

        ifMaster.KOR_Endpoint__c += '?serviceKey='+ API_KEY;

        request.setEndpoint(ifMaster.KOR_Endpoint__c);
        request.setMethod(ifMaster.KOR_Method__c);
        request.setHeader('Content-Type', ifMaster.KOR_Content_Type__c);
        request.setTimeout(120000);
        String body = JSON.serialize(input);
        System.debug('Request JSON ::: \n' + body);
        request.setBody(body);

        try {
            response = http.send(request);
        } catch (Exception e) {
            System.debug('KOR_IF_DATA_GO_BUSINESS_VALIDATE Callout Error(' + e.getLineNumber() +')\n' + e.getStackTraceString());
            throw e;
        }

        String responseBody = response.getBody();
        if (String.isBlank(responseBody)) {
            throw new CalloutException('API 응답이 비어 있습니다.');
        }
        System.debug('KOR_IF_DATA_GO_BUSINESS_VALIDATE responseBody: ' + responseBody);

        Output output = (Output) JSON.deserialize(responseBody, Output.class);
        System.debug('output : '+ output);
        return output;
    }
}