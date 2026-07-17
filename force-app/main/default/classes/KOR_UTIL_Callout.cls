/**
 * @description : callout ultility
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Jul-30-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Jul-30-2025     thanhdang.nguyen@daeunextier.com    created
 */
public virtual class KOR_UTIL_Callout {

    /* ******************************************************************************************************************************************************* */
    /* ********************************************************************* PROPERTIES ********************************************************************** */
    /* ******************************************************************************************************************************************************* */

    public HttpRequest                  request;
    public HttpResponse                 response;
    public Http                         httpInstance;

    private String                      method;
    private String                      endpoint;
    private Integer                     timeout;

    private Map<String, String>         headers;
    private Map<String, List<String>>   parameters;
    private String                      body;
    private Map<String, List<String>>   parametersBody;

    /* ****************************************************************************************************************************************************** */
    /* ********************************************************************** METHOODS ********************************************************************** */
    /* ****************************************************************************************************************************************************** */

    /**
     * constructor
     */
    public KOR_UTIL_Callout() {
        httpInstance    = new Http();
        response        = new HttpResponse();
        headers         = new Map<String,String>();
        parameters      = new Map<String,List<String>>();
        parametersBody  = new Map<String,List<String>>();
    }

    /**
     * @description : send Http request
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Jul-30-2025
     * @param       :
     * @return      : HttpResponse
     * @modLogs:
        ver     date            author                              modification
        1.0     Jul-30-2025     thanhdang.nguyen@daeunextier.com    created
    */
    public virtual HttpResponse send() {
        try {
            this.buildCallout();
            response = httpInstance.send(this.request);
        } catch(KOR_UTIL_CalloutException ex) {
            throw new KOR_UTIL_CalloutException(ex.getMessage());
        }
        return response;
    }

    /**
     * @description : build Http request
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Jul-30-2025
     * @param       :
     * @return      : HttpResponse
     * @modLogs:
        ver     date            author                              modification
        1.0     Jul-30-2025     thanhdang.nguyen@daeunextier.com    created
    */
    private virtual KOR_UTIL_Callout buildCallout() {
        // method is not set
        if (String.isBlank(this.method)) {
		    throw new KOR_UTIL_CalloutException('Method not found!');
        }

        // endpoint is not set
        if (String.isBlank(this.endpoint)) {
		    throw new KOR_UTIL_CalloutException('Endpoint not found!');
        }

        // timeout exceeds the maximum cumulative timeout (120s)
        if (this.timeout != null && this.timeout > 120000) {
		    throw new KOR_UTIL_CalloutException('Timeout maximum exceeded!');
		}

        this.request = new HttpRequest();
        this.request.setMethod(this.method);
        this.request.setEndpoint(buildEndpoint());

        // set timeout
        if (this.timeout != null) {
        	this.request.setTimeout(this.timeout);
        }

        // set body
        if (String.isNotBlank(this.body)) {
        	this.request.setBody(this.body);
        }

        // set body
        if (!parametersBody.isEmpty()) {
            this.request.setBody(buildStringParameter(parametersBody));
        }

        // set header
        if (!headers.isEmpty()) {
            for (String key : headers.keySet()) {
                String value = headers.get(key);
                if (String.isBlank(value)) {
                    throw new KOR_UTIL_CalloutException('Value of ' + key +  ' header can not be empty');
                }
                this.request.setHeader(key , value);
            }
        }

        return this;
    }

    /**
     * set method
     */
    public virtual KOR_UTIL_Callout method(String method) {
        this.method = method;
        return this;
    }

    /**
     * set end point
     */
    public virtual KOR_UTIL_Callout endPoint(String endpoint) {
        this.endPoint = endpoint;
        return this;
    }

    /**
     * set body
     */
    public virtual KOR_UTIL_Callout body(String body) {
        this.body = body;
        return this;
    }

    /**
     * set body from a JSON
     */
    public virtual KOR_UTIL_Callout bodyToJson(Object o) {
        this.body = JSON.serialize(o);
        return this;
    }

    /**
     * set timeout (milisecond)
     */
    public virtual KOR_UTIL_Callout timeout(Integer timeout) {
        this.timeout = timeout;
        return this;
    }

    /**
     * add header by single key and body
     */
    public virtual KOR_UTIL_Callout addHeader(String key, String body) {
        this.headers.put(key, body);
        return this;
    }

    /**
     * add header by a map of key and body
     */
    public virtual KOR_UTIL_Callout addHeader(Map<String, String> collectionHeaders) {
        if (collectionHeaders != null) {
            for (String header : collectionHeaders.keySet()) {
                this.headers.put(header, collectionHeaders.get(header));
            }
        }
        return this;
    }

    /**
     * add parameters by single key and value
     */
    public virtual KOR_UTIL_Callout addParameter(String key, String value) {
        if (this.parameters.get(key) == null) {
            // if param is not exist, initialize the key and an empty list of value
            this.parameters.put(key, new List<String>());
        }

        this.parameters.get(key).add(value);
        return this;
    }

    /**
     * add parameters by collection
     */
    public virtual KOR_UTIL_Callout addParameter(Map<String, List<String>> collectionParameters) {
        if (collectionParameters != null) {
            for (String parameter : collectionParameters.keySet()) {
                this.parameters.put(parameter, collectionParameters.get(parameter));
            }
        }
        return this;
    }

    /**
     * add parameter body by single key and value
     */
    public virtual KOR_UTIL_Callout addParameterBody(String key, String value) {
        if (this.parametersBody.get(key) == null) {
            this.parametersBody.put(key,  new List<String>());
        }

        this.parametersBody.get(key).add(value);
        return this;
    }

    /**
     * add parameter body by collection
     */
    public virtual KOR_UTIL_Callout addParameterBody(Map<String, List<String>> collectionParameters) {
        if (collectionParameters != null) {
            for (String parameter : collectionParameters.keySet()) {
                this.parametersBody.put(parameter, collectionParameters.get(parameter));
            }
        }
        return this;
    }

    /**
     * build query string with parameters
     */
    private virtual String buildEndpoint() {
        String endPoint = this.endpoint;

        if (this.parameters != null && !this.parameters.isEmpty()) {
            // if parameters is not empty, concat endpoint and parameter string
            endPoint += '?' + buildStringParameter(parameters);
        }

        return endPoint;
    }

    /**
     * convert parameters to string
     */
    private virtual String buildStringParameter(Map<String, List<String>> parameters) {
        List<String> paramArray = new List<String>();
        String paramString;
        List<String> encodedValues;

        for (String key : parameters.keySet()) {
            encodedValues = new List<String>();

            // encode each value
            for (String val : parameters.get(key)) {
                encodedValues.add(val != null ? EncodingUtil.urlEncode(val, 'UTF-8') : val);
            }

            paramString = key + '=' + String.join(encodedValues, ',');          // key=value,value,...
            paramArray.add(paramString);
        }

        return String.join(paramArray, '&');                                    // key1=value1,value2&key1=value3,value4&...
    }

    /**
     * custom exception
     */
    public class KOR_UTIL_CalloutException extends Exception {}
}