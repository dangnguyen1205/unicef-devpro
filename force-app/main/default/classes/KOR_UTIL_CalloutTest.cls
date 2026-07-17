@isTest
private with sharing class KOR_UTIL_CalloutTest {
    @isTest
    public static void testExecutionCalloutsUtilsSuccess(){

   	 	KOR_UTIL_Callout callout = new KOR_UTIL_Callout();
        System.Test.setMock(HttpCalloutMock.class, new KOR_UTIL_CalloutMock());

        Map<String,List<String>> parameters = new Map<String,List<String>>();
        Map<String,List<String>> parametersBody = new Map<String,List<String>>();
        Map<String,String> headers = new Map<String,String>();

        parameters.put('parameter', new List<String>{'','','',''});
        headers.put('header', 'header');

        callout
            .endPoint('http://www.salesforce.com')
            .method('POST')
            .addHeader('Content-Type','application/json')
            .addParameter('parameter1','')
            .addParameter(parameters)
            .addParameterBody('parameter1','parameter1')
            .addParameterBody(parameters)
            .addHeader('header1','valueHeader')
            .addHeader(headers)
            .body('body')
            .bodyToJson('')
            .timeout(10000);

        System.Test.startTest();

        HTTPResponse rep = callout.send();
        System.Test.stopTest();
        System.assertEquals(200, rep.getStatusCode());
    }

    @isTest
    public static void testExecutionCalloutsMethodNotFound(){

   	 	KOR_UTIL_Callout callout = new KOR_UTIL_Callout();
        System.Test.setMock(HttpCalloutMock.class, new KOR_UTIL_CalloutMock());

		  Map<String,List<String>> parameters = new Map<String,List<String>>();
        Map<String,String> headers = new Map<String,String>();

        parameters.put('parameter', new List<String>{'','','',''});
        headers.put('header', 'header');

        System.Test.startTest();
        Try{
          callout
            .endPoint('http://www.salesforce.com')
            .addHeader('Content-Type','application/json')
            .addParameter('parameter1','')
            .addParameter(parameters)
            .addHeader('header1','valueHeader')
            .addHeader(headers)
            .body('body')
            .bodyToJson('')
            .timeout(10000);

          callout.send();
        }catch(Exception e){
          System.assert(e.getMessage().contains('Method not found'));
        }

        System.Test.stopTest();
    }

    @isTest
    public static void testExecutionCalloutsEndPointNotFound(){

   	 	KOR_UTIL_Callout callout = new KOR_UTIL_Callout();
        System.Test.setMock(HttpCalloutMock.class, new KOR_UTIL_CalloutMock());

		Map<String,List<String>> parameters = new Map<String,List<String>>();
        Map<String,String> headers = new Map<String,String>();

        parameters.put('parameter', new List<String>{'','','',''});
        headers.put('header', 'header');

        System.Test.startTest();
        Try{
          callout
            .method('POST')
            .addHeader('Content-Type','application/json')
            .addParameter('parameter1','')
            .addParameter(parameters)
            .addHeader('header1','valueHeader')
            .addHeader(headers)
            .body('body')
            .bodyToJson('')
            .timeout(10000);

          callout.send();
        }catch(Exception e){
          System.assert(e.getMessage().contains('Endpoint not found!'));
        }

        System.Test.stopTest();

    }

    @isTest
    public static void testExecutionCalloutsTimeOutExceeded(){

   	 	KOR_UTIL_Callout callout = new KOR_UTIL_Callout();
        System.Test.setMock(HttpCalloutMock.class, new KOR_UTIL_CalloutMock());

		Map<String,List<String>> parameters = new Map<String,List<String>>();
        Map<String,String> headers = new Map<String,String>();

        parameters.put('parameter', new List<String>{'','','',''});
        headers.put('header', 'header');

        System.Test.startTest();
        Try{
          callout
            .endPoint('http://www.salesforce.com')
            .method('POST')
            .addHeader('Content-Type','application/json')
            .addParameter('parameter1','')
            .addParameter(parameters)
            .addHeader('header1','valueHeader')
            .addHeader(headers)
            .body('body')
            .bodyToJson('')
            .timeout(150000);

          callout.send();
        }catch(Exception e){
          System.assert(e.getMessage().contains('Timeout maximum exceeded!'));
        }

        System.Test.stopTest();

    }
}