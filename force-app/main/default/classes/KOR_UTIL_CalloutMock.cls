// @isTest
// global class KOR_UTIL_CalloutMock implements HttpCalloutMock {


//     global HTTPResponse respond(HTTPRequest req) {
//         HttpResponse res = new HttpResponse();
//         res.setHeader('Content-Type', 'application/json');
//         res.setBody('');
//         res.setStatusCode(200);
//         return res;
//     }
// }

/**
 * @description Reusable HttpCalloutMock class that allows custom configuration
 *              of response headers, body, and status code via constructor.
 * @author      thanhdang.nguyen@daeunextier.com (updated by Grok)
 * @date        Dec-29-2025
 */
@isTest
global class KOR_UTIL_CalloutMock implements HttpCalloutMock {

    // Properties to store mock response configuration
    private Map<String, String> headers;
    private String responseBody;
    private Integer statusCode;

    /**
     * @description Default constructor - returns a basic 200 OK with empty JSON body
     */
    global KOR_UTIL_CalloutMock() {
        this.headers = new Map<String, String>{'Content-Type' => 'application/json'};
        this.responseBody = '';
        this.statusCode = 200;
    }

    /**
     * @description Main constructor - allows full customization of the mock response
     * @param headers    Map of header name to header value (can be null or empty)
     * @param body       Response body as String (can be null)
     * @param statusCode HTTP status code (e.g., 200, 400, 500)
     */
    global KOR_UTIL_CalloutMock(Map<String, String> headers, String body, Integer statusCode) {
        this.headers = (headers != null) ? headers.clone() : new Map<String, String>{'Content-Type' => 'application/json'};
        this.responseBody = (body != null) ? body : '';
        this.statusCode = (statusCode != null) ? statusCode : 200;
    }

    /**
     * @description Implements the required respond method from HttpCalloutMock interface
     * @param req The incoming HTTP request (not used in this generic mock)
     * @return    Configured HttpResponse based on constructor parameters
     */
    global HTTPResponse respond(HTTPRequest req) {
        HttpResponse res = new HttpResponse();

        // Set all headers
        if (this.headers != null) {
            for (String key : this.headers.keySet()) {
                res.setHeader(key, this.headers.get(key));
            }
        }

        // Set body and status code
        res.setBody(this.responseBody);
        res.setStatusCode(this.statusCode);

        return res;
    }
}