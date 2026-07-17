/**
 * Created by daeu.10 on 2025-08-19.
 */

public with sharing class KOR_MarketingCloudRestService {
    // HttpRequest 객체를 반환하는 private static 메서드
    private static HttpRequest getHttpRequest(String endpoint, String payload, String method) {
        Http http = new Http();
        HttpRequest request = new HttpRequest();
        request.setEndpoint('callout:MarketingCloudRest' + endpoint);
        request.setMethod(method);
        request.setTimeout(20000);
        request.setHeader('Content-Type', 'application/json;charset=UTF-8');

        if (method != 'GET') {
            request.setBody(payload);
        }

        return request;
    }

    // 실제 호출을 수행하는 public 메서드 (예시)
    public static HttpResponse send(String endpoint, String payload, String method) {
        HttpRequest req = getHttpRequest(endpoint, payload, method);
        Http http = new Http();
        HttpResponse res = http.send(req);
        return res;
    }
}