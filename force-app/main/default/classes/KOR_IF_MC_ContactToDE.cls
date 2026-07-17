public with sharing class KOR_IF_MC_ContactToDE {
    private static final String DE_KEY = '51DE7AD1-AEBB-4165-B0F4-B85ECACDA7A3';

    public static HttpResponse insertOneContactToDE(Id contactId) {
        Contact con = [
                SELECT Id, Email, FirstName, LastName
                FROM Contact
                WHERE Id = :contactId
                LIMIT 1
        ];

        // items 배열 구성
        Map<String, Object> item = new Map<String, Object>{
                'Email' => con.Email,
                'Name'  => (con.FirstName != null ? con.FirstName : con.LastName)
        };
        Map<String, Object> body = new Map<String, Object>{ 'items' => new List<Object>{ item } };
        String payload = JSON.serialize(body);

        // 비동기 Rows 엔드포인트
        String endpoint = '/data/v1/async/dataextensions/key:' + DE_KEY + '/rows';

        try {
            HttpResponse res = KOR_MarketingCloudRestService.send(endpoint, payload, 'POST');
            Integer code = res.getStatusCode();
            if (code != 202 && code != 200 && code != 201) {
                // 실패 상세 로깅
                System.debug(LoggingLevel.ERROR, 'MC Async Rows 실패: ' + res.getStatus() + ' / ' + res.getBody());
                throw new CalloutException('MC Async Rows 실패: ' + res.getStatus());
            }
            return res;
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'MC Callout 예외: ' + e.getMessage());
            throw e;
        }
    }
}