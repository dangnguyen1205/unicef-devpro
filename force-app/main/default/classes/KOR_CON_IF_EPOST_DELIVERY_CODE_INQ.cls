public without sharing class KOR_CON_IF_EPOST_DELIVERY_CODE_INQ {
    
    private KOR_CON_IF_EPOST_DELIVERY_CODE_INQ(){}

    private static KOR_CON_IF_EPOST_DELIVERY_CODE_INQ instance = null;

    public static final Integer DEFAULT_PAGE_SIZE = 1000;

    public static KOR_CON_IF_EPOST_DELIVERY_CODE_INQ getInstance(){
        instance = new KOR_CON_IF_EPOST_DELIVERY_CODE_INQ();
        return instance;
    }

    private static final String IFID = 'IF_EPOST_DELIVERY_CODE_REQ';

    public class Input {
        public Input () {
            regKey = 'c617b71d9b4a27f281634018695890'; // 집배코드 조회 인증 키
            target = 'delivArea';
            option = '001';
            mdiv   = 1;
        }

        public String  target = 'delivArea'; // 
        public String  regKey = 'c617b71d9b4a27f281634018695890';// 인증키 (추후 메타데이터로 관리)
        public String  zip;    // 우편번호
        public String  addr;   // 조회하고자 하는 배달 주소지 주소 요청 변수
        public Integer mdiv   = 1;// 우편물 구분코드
        public String  option = '001'; // 우편물 구분코드
    }

    
    public class Output {
        
        public Output () {}
        
        public String  arrCnpoNm; 
        public String  delivPoNm; 
        public String  delivAreaCd; 
        public String  printAreaCd; 
        public String  inputZip; 
        public String  inputAddr; 
        public String  refineZip; 
        public String  refineAddr; 
        public String  courseNo; 
    }

    public Output execute(Input input) {
        
        Output output = new Output();
        output = sendRequest (input);
        
        return output;
    }

    private output sendRequest (Input input) {

        Http http     = new Http();
        HttpRequest  request  = new HttpRequest();
        HttpResponse response = new HttpResponse();

        KOR_IF_Master__c ifMaster = [
            SELECT  KOR_Endpoint__c, KOR_Method__c 
            FROM    KOR_IF_Master__c
            WHERE   Name  =: IFID
            LIMIT 1
        ][0];

        String endPoint = ifMaster.KOR_Endpoint__c;
        endPoint += '?target=' + input.target;
        endPoint += '&regKey=' + input.regKey;
        endPoint += '&zip='    + input.zip;
        endPoint += '&mdiv='   + input.mdiv;
        endPoint += '&option=' + input.option;
        endPoint += '&addr='   + EncodingUtil.urlEncode(input.addr, 'UTF-8');//EncodingUtil.urlEncode(input.addr, 'UTF-8');

        system.debug('endPoint : ' + endPoint);
        request.setMethod(ifMaster.KOR_Method__c);
        request.setEndPoint(endPoint);
         request.setHeader('Content-Type', 'application/json; charset=UTF-8');
        request.setHeader('Content-Length', '0');
        request.setHeader('Accept', 'application/xml');
        request.setTimeOut(120000);

        response = http.send(request);
        String responseBody = response.getBody();
        system.debug('responseBody : ' + responseBody);  

        Output output = new Output();// (Output) JSON.deserialize(responseBody, Output.class);
        system.debug('output : ' + output);  

        /*
        
        Http http     = new Http();

        HttpRequest  request  = new HttpRequest();
        HttpResponse response = new HttpResponse();
        String addr = EncodingUtil.urlEncode('경기도 양주시 회정로 109번길 60', 'UTF-8'); 

        request.setMethod('GET');
        request.setTimeOut(120000);
        request.setEndPoint('http://biz.epost.go.kr/KpostPortal/openapi?regkey=c617b71d9b4a27f281634018695890&target=delivArea&zip=11451&option=001&mdiv=1&addr=' + addr);
        request.setHeader('Content-Type', 'application/json; charset=UTF-8');
        response = http.send(request);
        request.setHeader('Accept', 'application/xml');

        String responseBody = response.getBody();
        system.debug('responseBody : ' + responseBody);  
        
        */
        return output;
    } 

    

}