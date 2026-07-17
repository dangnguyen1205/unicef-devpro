@RestResource(urlMapping='/UNICEF/send/result/alimtalk')
global without sharing class KOR_IF_BIZPPURIO_ALIMTALK_SEND_RESULT {
    @HttpPost
    global static void doPost() {
        RestRequest req = RestContext.request;
        String reqeustBody = req.requestBody.toString();
        system.debug('reqeustBody : ' + reqeustBody);
        // CallbackWrapper payload = (CallbackWrapper) JSON.deserialize(body, CallbackWrapper.class);
        RestContext.response.statusCode = 200; // Set HTTP status code (e.g., Created)
        RestContext.response.addHeader('Content-Type', 'application/json'); // Set Content-Type header
        RestContext.response.responseBody = Blob.valueOf('{"result": "success"}'); 
    }
}