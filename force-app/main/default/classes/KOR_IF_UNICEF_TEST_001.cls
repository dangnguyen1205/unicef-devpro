@isTest(SeeAllData=true)
private class KOR_IF_UNICEF_TEST_001 {

    public static final String TARGET_URL = 'https://unicefkr--devpro.sandbox.my.salesforce.com/services/apexrest/UNICEF/interface';

    // RestRequest 리턴하는 공통 메소드
    public static RestRequest getRestRequest(String jsonParam) {
        RestRequest request = new RestRequest();
        request.requestURI = TARGET_URL;
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        request.requestBody = Blob.valueOf(jsonParam);

        return request;
    }

    /**
     * @description KOR_IF_UNICEF_TEST_001.testUnicef001() TestCase
     */
    @isTest
    static void testVo() { // KOR_IF_ValueObject, KOR_IF_ValueRow
        Test.startTest();
        KOR_IF_BizException be = new KOR_IF_BizException();
        KOR_IF_JsonUtil ju = new KOR_IF_JsonUtil();// KOR_IF_JsonUtil 생성자 라인 처리
        // KOR_IF_KOR_IF_ValueObject
        KOR_IF_ValueObject vo = new KOR_IF_ValueObject();
        KOR_IF_ValueObject vo1 = new KOR_IF_ValueObject(0);
        KOR_IF_ValueObject vo2 = new KOR_IF_ValueObject('Id1');
        KOR_IF_ValueObject vo3 = new KOR_IF_ValueObject('Id2', 1);

        String inJson = '{"Interface_id":"IF_TEST_001","queryDebug":"true","contactId":"","contactName":""}';
        KOR_IF_ValueObject inputVo = KOR_IF_JsonUtil.getJsonParameter(inJson);        
        KOR_IF_ValueRow vrow = inputVo.getValueRow();
        Map<String,Object> dmap = (Map<String,Object>)JSON.deserializeUntyped(inJson);

        String a = '1';
        Object b = a;
        vo.getList();
        vo.getName();
        vo.getSize();
        inputVo.set('Id3','true');
        inputVo.set('Id4', b);
        inputVo.set(0,'Id5', b);
        inputVo.set(0, 'queryDebug', null);
        inputVo.removeMap('queryDebug');

        inputVo.addValueRow(0, vrow);
        inputVo.addValueRow(0, null);
        vo.addMap(dmap);
        vo.createRowInstance();
        vo.getValueRow();
        vo.getValueRow(0);
        vo.getString('Id1');

        vo.setString('Id1', a);
        vo.getString(0, 'Id1');

        vo.getMap();
        vo.getMap(0);

        vo.remove(0);

        // KOR_IF_ValueRow
        KOR_IF_ValueRow vr = new KOR_IF_ValueRow();
        KOR_IF_ValueRow vr1 = new KOR_IF_ValueRow(dmap);
        KOR_IF_ValueRow vr2 = new KOR_IF_ValueRow(vr);

        vr.cloneCopy();
        vr.getMap();
        vr.get('key');
        vr.get('key', 'defaultValue');
        vr1.get('queryDebug', 'false');

        vr.put('key', b);
        vr.clear();

        Test.stopTest();
    }

    @isTest(SeeAllData=true)
    static void testKOR_IF_MessageResource() {
        Test.startTest();
        KOR_IF_MessageResource mr = new KOR_IF_MessageResource();

        String msg1 = KOR_IF_MessageResource.getMessage('test', new String[]{'1'});
        String msg2 = KOR_IF_MessageResource.getMessageStrArr('test', new String[]{'1', '2'});
        
        Test.stopTest();
    }

    @isTest(SeeAllData=true)
    static void testKOR_IF_JsonUtil() {
        Test.startTest();
        KOR_IF_JsonUtil ju = new KOR_IF_JsonUtil();

        Map<String, String> param = new Map<String, String>();
        param.put('A', '111');

        String jsonString = JSON.serialize(param);
        KOR_IF_ValueObject vo =  KOR_IF_JsonUtil.getJsonParameter(jsonString);

        Test.stopTest();
    }

    @isTest(SeeAllData=true)
    static void testKOR_IF_MetaDataHelper() { // KOR_IF_MetaDataHelper.cls 테스트
        Test.startTest();
        KOR_IF_MetaDataHelper md = new KOR_IF_MetaDataHelper();

        Object thisDate = KOR_IF_MetaDataHelper.getObject2String('THIS_XX_()', 'DATE');
        Object lastDate = KOR_IF_MetaDataHelper.getObject2String('LAST_XX_()', 'DATE');
        Object nextDate = KOR_IF_MetaDataHelper.getObject2String('NEXT_XX_()', 'DATE');
        Object thisDatetime = KOR_IF_MetaDataHelper.getObject2String('THIS_XX_()', 'DATETIME');
        Object lastDatetime = KOR_IF_MetaDataHelper.getObject2String('LAST_XX_()', 'DATETIME');
        Object nextDatetime = KOR_IF_MetaDataHelper.getObject2String('NEXT_XX_()', 'DATETIME');
        Object noType = KOR_IF_MetaDataHelper.getObject2String('NoValue', 'NOTYPE');

        Date getTodayDate = KOR_IF_MetaDataHelper.getDate2String('TODAY()');
        Date getYesterdayDate = KOR_IF_MetaDataHelper.getDate2String('YESTERDAY()');
        Date getTomorrowDate = KOR_IF_MetaDataHelper.getDate2String('TOMORROW()');
        Date getTOSTARTOFWEEKDate = KOR_IF_MetaDataHelper.getDate2String('TOSTARTOFWEEK()');
        Date getTOENDOFWEEKDate = KOR_IF_MetaDataHelper.getDate2String('TOENDOFWEEK()');
        Date getTOSTARTOFMONTHDate = KOR_IF_MetaDataHelper.getDate2String('TOSTARTOFMONTH()');
        Date getTOENDOFMONTHDate = KOR_IF_MetaDataHelper.getDate2String('TOENDOFMONTH()');
        Date getLastNDaysDate = KOR_IF_MetaDataHelper.getDate2String('LAST_N_DAYS:30');
        Date getSomeDate = KOR_IF_MetaDataHelper.getDate2String('20231124');

        // 한화정밀기계 추가
        Date getDateformat1 = KOR_IF_MetaDataHelper.getDateFormat('');
        Date getDateformat2 = KOR_IF_MetaDataHelper.getDateFormat('00000000');
        Date getDateformat5 = KOR_IF_MetaDataHelper.getDateFormat('20240101');
        Date getDateformat6 = KOR_IF_MetaDataHelper.getDateFormat('10000101');
        Date getDateformat7 = KOR_IF_MetaDataHelper.getDateFormat('99991231');

        Object obj1  = 'THIS_MONTH()';
        String test1 = KOR_IF_MetaDataHelper.getBindString(obj1, null);
        Object obj2  = 'LAST_MONTH()';
        String test2 = KOR_IF_MetaDataHelper.getBindString(obj2, null);
        Object obj3  = 'NEXT_MONTH()';
        String test3 = KOR_IF_MetaDataHelper.getBindString(obj3, null);
        Object obj4  = 'Account';
        String test4 = KOR_IF_MetaDataHelper.getBindString(obj4, null, 'LIKE');
        String test5 = KOR_IF_MetaDataHelper.getBindString(obj4, null, 'IN');
        String test6 = KOR_IF_MetaDataHelper.getBindString(obj4, null, 'NOT LIKE');
        String test7 = KOR_IF_MetaDataHelper.getBindString('NULL', null);

        Account acc = [SELECT Id FROM Account ORDER BY Id desc LIMIT 1];
        Object accId  = acc.Id;
        String test8  = KOR_IF_MetaDataHelper.getBindString(accId, null, 'LIKE');
        String test9  = KOR_IF_MetaDataHelper.getBindString(accId, null, 'IN');
        String test10 = KOR_IF_MetaDataHelper.getBindString(accId, null, 'NOT LIKE');

        String date1     = KOR_IF_MetaDataHelper.getBindString(Date.today(), null);
        String datetime1 = KOR_IF_MetaDataHelper.getBindString(Datetime.now(), null);
        String time1     = KOR_IF_MetaDataHelper.getBindString(Time.newInstance(18, 30, 2, 20), null);
        String integer1  = KOR_IF_MetaDataHelper.getBindString('1', null);
        Integer integer2 = KOR_IF_MetaDataHelper.getInteger2String('1');
        Integer integer3 = KOR_IF_MetaDataHelper.getInteger2String('');
        Integer integer4 = KOR_IF_MetaDataHelper.getInteger2String('', 0);
        Integer integer5 = KOR_IF_MetaDataHelper.getInteger2String('1', 0);
        Long long1       = 4271990;
        String lString   = KOR_IF_MetaDataHelper.getBindString(long1, null);
        Long long2       = KOR_IF_MetaDataHelper.getLong2String('4271990');
        Long long3       = KOR_IF_MetaDataHelper.getLong2String('');
        Long long4       = KOR_IF_MetaDataHelper.getLong2String('', 4271990);
        Long long5       = KOR_IF_MetaDataHelper.getLong2String('4271990', 4271990);
        Decimal decimal1 = 19;
        String dcString  = KOR_IF_MetaDataHelper.getBindString(decimal1, null);
        Decimal decimal2 = KOR_IF_MetaDataHelper.getDecimal2String('19');
        Decimal decimal3 = KOR_IF_MetaDataHelper.getDecimal2String('');
        Decimal decimal4 = KOR_IF_MetaDataHelper.getDecimal2String('', 19);
        Decimal decimal5 = KOR_IF_MetaDataHelper.getDecimal2String('19', 19);
        Double double1   = 1261992;
        String doString  = KOR_IF_MetaDataHelper.getBindString(double1, null);
        Double double2   = KOR_IF_MetaDataHelper.getDouble2String('1261992');
        //Double double3   = KOR_IF_MetaDataHelper.getDouble2String('null');
        Double double4   = KOR_IF_MetaDataHelper.getDouble2String('');
        Double double5   = KOR_IF_MetaDataHelper.getDouble2String('1261992', 1261992);
        Double double6   = KOR_IF_MetaDataHelper.getDouble2String('', 1261992);
        List<Object> listObj = new List<Object>();
        String listString = KOR_IF_MetaDataHelper.getBindString(listObj, null);
        String jStr   = '{"Interface_id":"IF_TEST_013","queryDebug":"true"}';
        Blob blob1    = KOR_IF_MetaDataHelper.getBlod2String(jStr);
        Id   id1      = KOR_IF_MetaDataHelper.getId2String((String) accId);
        Boolean bool1 = KOR_IF_MetaDataHelper.getBoolean2String('null');
        Boolean bool2 = KOR_IF_MetaDataHelper.getBoolean2String('false');

        String todayDate = KOR_IF_MetaDataHelper.getString2Object(Date.today());
        String nowDatetime = KOR_IF_MetaDataHelper.getString2Object(Datetime.now());
        String thisTime  = KOR_IF_MetaDataHelper.getString2Object(Time.newInstance(18, 30, 2, 20));
        String intStr    = KOR_IF_MetaDataHelper.getString2Object(Integer.valueOf('1'));
        String longStr   = KOR_IF_MetaDataHelper.getString2Object(Long.valueOf(lString));
        String deciStr   = KOR_IF_MetaDataHelper.getString2Object(Decimal.valueOf(double1));
        String douStr    = KOR_IF_MetaDataHelper.getString2Object(Double.valueOf(doString));
        String objStr    = KOR_IF_MetaDataHelper.getString2Object(listObj);

        String validStr1 = KOR_IF_MetaDataHelper.isValidaton2Object('11', 'BOOLEAN');
        String validStr2 = KOR_IF_MetaDataHelper.isValidaton2Object('11', 'ID');
        String validStr3 = KOR_IF_MetaDataHelper.isValidaton2Object('11', 'BLOB');
        String validStr4 = KOR_IF_MetaDataHelper.isValidaton2Object('11', 'DATE');
        String validStr5 = KOR_IF_MetaDataHelper.isValidaton2Object('11', 'DATETIME');
        String validStr6 = KOR_IF_MetaDataHelper.isValidaton2Object('11', 'INTEGER');
        String validStr7 = KOR_IF_MetaDataHelper.isValidaton2Object('11', 'LONG');
        String validStr8 = KOR_IF_MetaDataHelper.isValidaton2Object('11', 'DECIMAL');
        String validStr9 = KOR_IF_MetaDataHelper.isValidaton2Object('11', 'DOUBLE');

        Decimal dc1 = KOR_IF_MetaDataHelper.getDecimalGroup2String(null);
        Decimal dc2 = KOR_IF_MetaDataHelper.getDecimalGroup2String('1234567890');
        Decimal dc3 = KOR_IF_MetaDataHelper.getDecimalGroup2String(null, 0);
        Decimal dc4 = KOR_IF_MetaDataHelper.getDecimalGroup2String('1234567890', 0);

        // Record Type
        Map<String, Id> contactRecordMap = KOR_IF_MetaDataHelper.recordTypeMap('Contact');
        for (String KeyName : contactRecordMap.keySet()) {
            String recordTypeId = KOR_IF_MetaDataHelper.getRecordTypeInfoByIdOrDeveloperName(KeyName);
            Id recordTypeId2 = KOR_IF_MetaDataHelper.recordTypeIdByName('Contact', KeyName);
        }

        Object upperKeyMap = KOR_IF_MetaDataHelper.getUpperKeyToMap(contactRecordMap, 'MANAGER');

        String change1 = KOR_IF_MetaDataHelper.changeFieldForFuntion('id1', 'id1', 'yyyyMMdd()', 'field');
        String change2 = KOR_IF_MetaDataHelper.changeFieldForFuntion('id1', 'id1', 'yyyyMMdd()', 'select');
        String change3 = KOR_IF_MetaDataHelper.changeFieldForFuntion('id1', 'id1', 'yyyyMMdd()', 'select1');

        KOR_IF_MetaDataHelper.testDummy();
        Test.stopTest();
    }

    // @isTest(SeeAllData=true)
    // static void testIFErrorNoticeImpl() { // 이메일 발송 클래스
    //     String jsonString= '{"Interface_id":"IF_ERROR_NOTICE","queryDebug":"false","subject":"테스트 제목","contents":"테스트 본문","seq":"1","sender":"cnaif@hankyung.com.dev1","senderName":"중계서버 관리자","receiver":"jamespark@daeucna.com,psh2724@naver.com","serviceId":"IF_TEST_001","serviceName":"IF_TEST_001","errMsg":"테스트 에러메시지"}';
    //     KOR_IF_ValueObject inputVo = KOR_IF_JsonUtil.getJsonParameter(jsonString);

    //     Test.startTest();
    //     IF_ERROR_NOTICE impl = new IF_ERROR_NOTICE();
    //     impl.execute(inputVo, new List<String>());
    //     Test.stopTest();
    // }

    // @isTest(SeeAllData=true)
    // static void testIFCLEARLOGImpl() { // 인터페이스 서비스 로그 삭제
    //     String jsonString= '{"Interface_id":"IF_CLEAR_LOG","queryDebug":"false"}';
    //     KOR_IF_ValueObject inputVo = KOR_IF_JsonUtil.getJsonParameter(jsonString);

    //     Test.startTest();
    //     IF_CLEAR_LOG impl = new IF_CLEAR_LOG();
    //     impl.execute(inputVo, new List<String>());
        
    //     Test.stopTest();
    // }

   
}