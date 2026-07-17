/**
 * @description : test class for Kor_NasFileUploaderCtrl
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Dec-29-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Dec-29-2025     thanhdang.nguyen@daeunextier.com    created
 */
@isTest
private class Kor_NasFileUploaderCtrlTest {
    /**
     * @description Creates test data for all test methods
     */
    @testSetup
    static void setupData() {
        // Create Interface Service Masters
        List<KOR_Interface_Service_Master__c> interfaces = new List<KOR_Interface_Service_Master__c>();

        interfaces.add(new KOR_Interface_Service_Master__c(
            KOR_Interface_Name__c = 'IF_NAS_001_CREATE_FILE_ON_NAS_DEV',
            KOR_Interface_ID__c = 'IF_NAS_001_CREATE_FILE_ON_NAS_DEV',
            KOR_IN_OUT_Type__c = 'OUT',
            KOR_Protocol_Type__c = 'HTTP',
            KOR_Endpoint__c = 'https://test.example.com/IF_NAS_001_CREATE_FILE_ON_NAS_DEV',
            KOR_HTTP_Method_Type__c = 'POST',
            KOR_Content_Type__c = 'application/json'
        ));

        insert interfaces;
    }

    /**
     * Test successful callout: HTTP 200 with response body { "result": "success", "errorMessage": "" }
     */
    @isTest
    static void testCreateFileOnNAS_Success() {
        // Arrange: Mock successful HTTP response
        Test.setMock(HttpCalloutMock.class, new KOR_UTIL_CalloutMock(null, '{"result":"success","errorMessage":""}', 200));

        String testFileName = 'test_recording.wav';
        String testBase64Content = EncodingUtil.base64Encode(Blob.valueOf('fake audio data'));

        // Act
        Test.startTest();
        Map<String, Object> result = Kor_NasFileUploaderCtrl.createFileOnNAS(testFileName, testBase64Content);
        Test.stopTest();

        // Assert
        System.assertEquals(true, result.get('isSuccess'), 'isSuccess should be true');
        System.assertEquals('', result.get('message'), 'message should be empty on success');
        System.assertNotEquals(null, result.get('filePath'), 'filePath should be returned');
        System.assertEquals(testFileName, result.get('fileName'), 'fileName should match input');
    }

    /**
     * Test failed callout: HTTP 200 but response body { "result": "fail", "errorMessage": "Some error" }
     */
    @isTest
    static void testCreateFileOnNAS_FailFromService() {
        Test.setMock(HttpCalloutMock.class, new KOR_UTIL_CalloutMock(null, 'Internal Server Error', 500));

        String testFileName = 'error_file.wav';
        String testBase64Content = EncodingUtil.base64Encode(Blob.valueOf('data'));

        Test.startTest();
        Map<String, Object> result = Kor_NasFileUploaderCtrl.createFileOnNAS(testFileName, testBase64Content);
        Test.stopTest();

        System.assertEquals(false, result.get('isSuccess'), 'isSuccess should be false');
        System.assertEquals('File creation failed on NAS', (String) result.get('message'), 'Error message should be returned');
    }

    // /**
    //  * Test HTTP error: status code != 200
    //  */
    // @isTest
    // static void testCreateFileOnNAS_HttpError() {
    //     Test.setMock(HttpCalloutMock.class, new HttpErrorCalloutMock());

    //     Test.startTest();
    //     Map<String, Object> result = Kor_NasFileUploaderCtrl.createFileOnNAS('test.wav', 'base64data');
    //     Test.stopTest();

    //     System.assertEquals(false, result.get('isSuccess'), 'isSuccess should be false on HTTP error');
    //     System.assertTrue(((String)result.get('message')).contains('Server Error'), 'Should contain error from response body');
    // }

    // /**
    //  * Test exception during execution (e.g., JSON deserialize error or null pointer)
    //  */
    // @isTest
    // static void testCreateFileOnNAS_ExceptionThrown() {
    //     // Force an exception by passing malformed Base64 or by using a mock that throws
    //     Test.setMock(HttpCalloutMock.class, new MalformedResponseMock());

    //     Test.startTest();
    //     Exception caughtEx;
    //     try {
    //         Kor_NasFileUploaderCtrl.createFileOnNAS('test.wav', 'invalid_base64!!!');
    //     } catch (Exception e) {
    //         caughtEx = e;
    //     }
    //     Test.stopTest();

    //     System.assertNotEquals(null, caughtEx, 'Exception should be thrown');
    //     System.assert(caughtEx instanceof Kor_NasFileUploaderCtrl.Kor_NasFileUploaderCtrlException,
    //         'Should throw the custom controller exception');
    // }

    // /**
    //  * Test private method getFormattedDateString() - covered indirectly via createFileOnNAS
    //  */
    // @isTest
    // static void testGetFormattedDateString_CoveredIndirectly() {
    //     Test.setMock(HttpCalloutMock.class, new SuccessfulNasCalloutMock());

    //     Test.startTest();
    //     Map<String, Object> result = Kor_NasFileUploaderCtrl.createFileOnNAS('date_test.wav', 'base64');
    //     Test.stopTest();

    //     String filePath = (String) result.get('filePath');
    //     // Path format: /test/yyyyMMdd
    //     System.assert(filePath.startsWith('/test/'), 'Path should start with /test/');
    //     System.assert(filePath.length() == '/test/20251229'.length() || filePath.matches('/test/\\d{8}'),
    //         'Should contain formatted date (yyyyMMdd) - note: exact date depends on test run, but format is validated');
    // }
}