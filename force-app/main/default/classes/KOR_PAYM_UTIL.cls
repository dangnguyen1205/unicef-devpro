/************************************************************************************
 * File Name   		: KOR_PAYM_UTIL
 * Author	  		: sj.Kang
 * Date				: 2025-06-26
 * Tester	  		:
 * Description 		:
 * Modification Log
 * ===================================================================================
 * Ver      Date            Author          Modification
 * ===================================================================================
 *  1.0      2025-06-26        sj.Kang            Create
 * **********************************************************************************/
public class KOR_PAYM_UTIL {

    private static final String IF_ACCOUNT_VALIDATION_ID = 'IF_VALIDATION_ACCOUNT_KCP_PROD'; //Validation Account Info
    private static final String IF_ISSUE_BATCHKEY_ID = 'IF_ISSUEBATCHKEY_KCP_PROD'; // Issue Card BatchKey
    private static final String IF_PAYMENT_CARD_BATCHKEY_ID = 'IF_PAYMENT_CARD_BATCHKEY_KCP_PROD'; //Pay Card with BatchKey
    private static final String IF_PAYMENT_CARD_ID = 'IF_PAYMENT_CARD_KCP_PROD'; //Pay Card with BatchKey
    private static final String IF_PAYMENT_NAVERPAY_ID = 'IF_PAYMENT_NAVERPAY_ID_DEV'; //Pay NaverPay

    private static final String IF_PAYMENT_CARD_CANCEL_ID = 'IF_PAYMENT_CARD_CANCEL_PROD'; // Cancel Card Paid
    private static final String IF_PAYMENT_NAVERPAY_CANCEL_ID = 'IF_PAYMENT_NAVERPAY_CANCEL_PROD'; // NaverPay
    private static final String IF_VIRTUAL_ACCOUNT_REFUND_KCP_004 = 'IF_KCP_004'; // refund virtual account

    private static final String NAVERPAY_CANCELING_SUCCESS_CODE = 'Success';

    public static final Boolean IS_SANDBOX {
        get {
            if (IS_SANDBOX == null) {
                IS_SANDBOX = [SELECT IsSandbox FROM Organization].IsSandbox;
            }
            return IS_SANDBOX;
        }
        set;
    }

    //NAVER Billkey Pay
    public static Map<String, String> doPaymentNaverPay (PaymentNaverPayRequestWrapper requestWrapper) {
        Map<String, String> resultMap = new Map<String, String>();
        resultMap.put('resultMsg', 'Success^||^결제가 완료되었습니다.');
        resultMap.put('failReason', '');
        resultMap.put('isSuccess', 'true');
        try {
            //todo Set auth Key In SF ? or FIT ?
            //String jsonBody = buildRequestBodySetDefaultValue(requestWrapper, 'NaverRelayPay');
            String jsonBody = JSON.serialize(requestWrapper);
            HttpResponse response = new KOR_IF_UTIL(IF_PAYMENT_NAVERPAY_ID).webCallout(null, null, jsonBody, null, 110000, true);

            PaymentNaverPayFullResponseWrapper parsedRes = (PaymentNaverPayFullResponseWrapper) JSON.deserialize(response.getBody(), PaymentNaverPayFullResponseWrapper.class);

            if (response.getStatusCode() != 200) {
                return setError('Payment', resultMap, 'HTTP 오류', parsedRes.resultData.message);
            }

            if (parsedRes.resultCode == '-9997') {
                return setError('Payment', resultMap, 'FIT 오류', parsedRes.resultData.message);
            }

            if (parsedRes.resultData.code != 'Success') {
                System.debug('resultDAta > ' + parsedRes.resultData);
                return setError('Payment', resultMap, '네이버페이 오류', parsedRes.resultData.message);
            }
            // SF 에서는 정기결제만 진행 정기결제 Chain Id 인입
            Unicef_PaymentInfo__mdt certInfo =  [SELECT KOR_kcp_cert_info__c
                    ,KOR_Naver_Chain_Id__c
                    ,KOR_Naver_Client_Id__c
                    ,KOR_Naver_Client_Secret__c
            FROM Unicef_PaymentInfo__mdt
            WHERE DeveloperName = 'NaverRelayPay'
            LIMIT 1];

            // Success
            resultMap.put('paymentId', parsedRes.resultData.body.paymentId); //승인번호
            resultMap.put('merchantPayKey', parsedRes.resultData.body.detail.merchantPayKey); //결제번호
            resultMap.put('payHistId', parsedRes.resultData.body.detail.payHistId);
            resultMap.put('chainId', certInfo.KOR_Naver_Chain_Id__c);
            return resultMap;

        } catch (Exception e) {
            return setError('Payment', resultMap, '시스템 오류', e.getMessage() + ' (Line: ' + e.getLineNumber() + ')');
        }
    }

    //즉시 카드결제 //todo : 카드 즉시결제 분기 처리 필요
    public static Map<String, String> doPaymentCard (PaymentCardRequestWrapper requestWrapper) {
        Map<String, String> resultMap = new Map<String, String>();
        resultMap.put('resultMsg' , 'Success^||^결제가 완료되었습니다.');
        resultMap.put('failReason' , '');
        resultMap.put('isSuccess' , 'true');

        try {
            //즉시결제는 모두 수기카드 결제 사이트 코드를 사용
            String jsonBody = buildRequestBodySetDefaultValue(requestWrapper, 'PaymentCard');
            HttpResponse response = new KOR_IF_UTIL(IF_PAYMENT_CARD_ID).webCallout(null, null, jsonBody, null, 110000, true);

            if (response.getStatusCode() != 200) {
                return setError('Payment', resultMap, 'HTTP 오류', response.getBody());
            }

            PaymentCardFullResponseWrapper parsedRes = (PaymentCardFullResponseWrapper) JSON.deserialize(response.getBody(), PaymentCardFullResponseWrapper.class);

            if (parsedRes.resultCode == '-9997') {
                return setError('Payment', resultMap, 'FIT 오류', parsedRes.resultData.res_msg);
            }

            if (parsedRes.resultData.res_cd != '0000') {
                System.debug('resultDAta > ' + parsedRes.resultData);
                return setError('Payment', resultMap, 'KCP 오류', parsedRes.resultData.res_msg);
            }
            // Success
            resultMap.put('ordr_idxx', requestWrapper.ordr_idxx);
            resultMap.put('kcp_site_cd', requestWrapper.site_cd);
            resultMap.put('tno', parsedRes.resultData.tno);
            resultMap.put('app_no', parsedRes.resultData.app_no);
            return resultMap;

        } catch (Exception e) {
            return setError('Payment', resultMap, '시스템 오류', e.getMessage() + ' (Line: ' + e.getLineNumber() + ')');
        }
    }

    //배치키 카드결제
    public static Map<String, String> doPaymentCardBatchkey (PaymentCardRequestWrapper requestWrapper) {
        Map<String, String> resultMap = new Map<String, String>();
        resultMap.put('resultMsg' , 'Success^||^결제가 완료되었습니다.');
        resultMap.put('failReason' , '');
        resultMap.put('isSuccess' , 'true');

        try {
            //즉시결제는 모두 수기카드 결제 사이트 코드를 사용 //tx-type 이 다름
            String jsonBody = buildRequestBodySetDefaultValue(requestWrapper, 'PaymentCardBatchkey');
            HttpResponse response = new KOR_IF_UTIL(IF_PAYMENT_CARD_BATCHKEY_ID).webCallout(null, null, jsonBody, null, 110000, true);

            if (response.getStatusCode() != 200) {
                return setError('Payment', resultMap, 'HTTP 오류', response.getBody());
            }

            PaymentCardFullResponseWrapper parsedRes = (PaymentCardFullResponseWrapper) JSON.deserialize(response.getBody(), PaymentCardFullResponseWrapper.class);

            if (parsedRes.resultCode == '-9997') {
                return setError('Payment', resultMap, 'FIT 오류', parsedRes.resultData.res_msg);
            }

            if (parsedRes.resultData.res_cd != '0000') {
                System.debug('resultDAta > ' + parsedRes.resultData);
                return setError('Payment', resultMap, 'KCP 오류', parsedRes.resultData.res_msg);
            }
            // Success
            resultMap.put('ordr_idxx', requestWrapper.ordr_idxx);
            resultMap.put('kcp_site_cd', requestWrapper.site_cd);
            resultMap.put('tno', parsedRes.resultData.tno);
            resultMap.put('app_no', parsedRes.resultData.app_no);
            return resultMap;

        } catch (Exception e) {
            return setError('Payment', resultMap, '시스템 오류', e.getMessage() + ' (Line: ' + e.getLineNumber() + ')');
        }
    }


    public static Map<String, String> doCreateBatchKey(BatchKeyRequestWrapper requestWrapper) {
        Map<String, String> resultMap = new Map<String, String>{
                'resultMsg'  => 'Success^||^배치키 발급을 성공하였습니다.',
                'failReason' => '',
                'isSuccess'  => 'true'
        };

        try {
            String jsonBody = buildRequestBodySetDefaultValue(requestWrapper, 'IssueBatchKey');
            HttpResponse response = new KOR_IF_UTIL(IF_ISSUE_BATCHKEY_ID).webCallout(null, null, jsonBody, null, 110000, true);

            if (response.getStatusCode() != 200) {
                return setError('BatchKey', resultMap, 'HTTP 오류', response.getBody());
            }

            BatchKeyFullResponseWrapper parsedRes = (BatchKeyFullResponseWrapper) JSON.deserialize(response.getBody(), BatchKeyFullResponseWrapper.class);

            if (parsedRes.resultCode == '-9997') {
                return setError('BatchKey', resultMap, 'FIT 오류', parsedRes.resultData.res_msg);
            }

            if (parsedRes.resultData.res_cd != '0000') {
                System.debug('resultDAta > ' + parsedRes.resultData);
                return setError('BatchKey', resultMap, 'KCP 오류', parsedRes.resultData.res_msg);
            }

            // Success
            resultMap.put('batchKey', parsedRes.resultData.batch_key);
            return resultMap;

        } catch (Exception e) {
            return setError('BatchKey', resultMap, '시스템 오류', e.getMessage() + ' (Line: ' + e.getLineNumber() + ')');
        }
    }

    public static Map<String, String> validationAccount(ValidateAccountRequestWrapper objAccountRequestWrapper) {
        Map<String, String> resultMap = new Map<String, String>();
        resultMap.put('resultMsg' , 'Success^||^검증완료 되었습니다.');
        resultMap.put('failReason' , '');
        resultMap.put('isSuccess' , 'true');

        try {
            // 요청 객체 생성 및 데이터 세팅
            //기본값 세팅 // JSON 문자열로 변환 후 Body에 세팅
            String jsonBody = buildRequestBodySetDefaultValue(objAccountRequestWrapper, 'ValidateAccount');

            // make callout request
            HttpResponse response = new KOR_IF_UTIL(IF_ACCOUNT_VALIDATION_ID).webCallout(null, null, jsonBody, null, 110000, true);
            if (response.getStatusCode() == 200) {
                ValidateAccountResponseWrapper res = (ValidateAccountResponseWrapper) JSON.deserialize(response.getBody(), ValidateAccountResponseWrapper.class);
                if(res.res_cd == '0000') {
                    //return
                } else {
                    resultMap.put('isSuccess', 'false');
                    resultMap.put('resultMsg' , 'error^||^계좌검증에 실패하였습니다. 실패사유 : ' + res.res_msg);
                    resultMap.put('failReason' , res.res_msg);
                }
            } else {
                resultMap.put('isSuccess', 'false');
                resultMap.put('resultMsg' , 'error^||^계좌검증에 실패하였습니다. 실패사유 : ' + response.getBody());
                resultMap.put('failReason' , response.getBody());
            }
        } catch(Exception e) {
            resultMap.put('isSuccess', 'false');
            resultMap.put('resultMsg' , 'error^||^계좌검증에 실패하였습니다. 실패사유 : ' + e.getMessage() + ' ' + e.getLineNumber());
            resultMap.put('failReason' , '시스템 오류');
        }
        return resultMap;
    }

    // build RequestData set Default Value
    public static String buildRequestBodySetDefaultValue(Object requestWrapper, String wrapperType) {
        String responseData;

        // retrieve metadata corresponds to wrapperType
        Unicef_PaymentInfo__mdt certInfo =  [SELECT KOR_kcp_cert_info__c
                                                ,KOR_kcp_site_code__c
                                                ,KOR_kcp_site_name__c
                                                ,KOR_kcp_pay_method__c
                                                ,KOR_kcp_mod_type__c
                                                ,KOR_kcp_sub_type__c
                                                ,KOR_kcp_group_id__c
                                                ,KOR_kcp_sign_txtype__c
                                                ,KOR_kcp_tx_type__c
                                                ,KOR_kcp_currency__c
                                                ,KOR_kcp_quota__c
                                                ,KOR_Naver_Chain_Id__c
                                                ,KOR_Naver_Client_Id__c
                                                ,KOR_Naver_Client_Secret__c
                                            FROM Unicef_PaymentInfo__mdt
                                            WHERE DeveloperName = :wrapperType
                                            LIMIT 1];

        switch on wrapperType {
            when 'ValidateAccount' {
                ValidateAccountRequestWrapper requestData = (ValidateAccountRequestWrapper) requestWrapper;
                requestData.site_cd             = certInfo.KOR_kcp_site_code__c;
                requestData.kcp_cert_info       = certInfo.KOR_kcp_cert_info__c;
                requestData.pay_method          = certInfo.KOR_kcp_pay_method__c;
                requestData.mod_type            = certInfo.KOR_kcp_mod_type__c;
                requestData.mod_sub_type        = certInfo.KOR_kcp_sub_type__c;

                responseData = JSON.serialize(requestData);
            }
            when 'IssueBatchKey' {
                BatchKeyRequestWrapper requestData = (BatchKeyRequestWrapper) requestWrapper;
                requestData.site_cd             = certInfo.KOR_kcp_site_code__c;
                requestData.kcp_cert_info       = certInfo.KOR_kcp_cert_info__c;
                requestData.pay_method          = certInfo.KOR_kcp_pay_method__c;
                requestData.group_id            = certInfo.KOR_kcp_group_id__c;
                requestData.sign_txtype         = certInfo.KOR_kcp_sign_txtype__c;
                requestData.tx_type             = certInfo.KOR_kcp_tx_type__c;

                responseData = JSON.serialize(requestData);
            }
            when 'PaymentCard', 'PaymentCardBatchkey' {
                PaymentCardRequestWrapper requestData = (PaymentCardRequestWrapper) requestWrapper;
                requestData.site_cd             = certInfo.KOR_kcp_site_code__c;
                requestData.kcp_cert_info       = certInfo.KOR_kcp_cert_info__c;
                requestData.pay_method          = certInfo.KOR_kcp_pay_method__c;
                requestData.card_tx_type        = certInfo.KOR_kcp_tx_type__c;
                requestData.currency1           = certInfo.KOR_kcp_currency__c;
                requestData.quota               = certInfo.KOR_kcp_quota__c;
                requestData.bt_group_id         = certInfo.KOR_kcp_group_id__c;

                responseData = renameJsonKey(JSON.serialize(requestData), 'currency1', 'currency'); // currency1 -> currency 로 키명 변경
            }
            when 'CancelCard' {
                PaymentCancelRequestWrapper requestData = (PaymentCancelRequestWrapper) requestWrapper;
                String data = requestData.site_cd + '^' + requestData.tno + '^' + requestData.mod_type;
                requestData.kcp_sign_data           = getRequestSignature(data, 'RSA-SHA256', 'kcpalias');
                requestData.kcp_cert_info           = certInfo.KOR_kcp_cert_info__c;

                responseData = JSON.serialize(requestData);
            }
            when 'CancelVA_DEV' {
                VirtualAccountRefundRequestWrapper requestData = (VirtualAccountRefundRequestWrapper) requestWrapper;
                String data = requestData.site_cd + '^' + requestData.tno + '^' + requestData.mod_type;
                requestData.kcp_sign_data           = getRequestSignature(data, 'RSA-SHA256', 'devkcpvaalias');
                requestData.kcp_cert_info           = certInfo.KOR_kcp_cert_info__c;

                responseData = JSON.serialize(requestData);
            }
            //todo Delete or Use
            when 'NaverRelayPay' {
                PaymentNaverPayRequestWrapper requestData = (PaymentNaverPayRequestWrapper) requestWrapper;

            }
        }

        return responseData;
    }

    /**
     * @description : generate request signature
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Sep-05-2025
     * @param       :
     * @return      :
     * @modLogs:
        ver     date            author                              modification
        1.0     Sep-05-2025     thanhdang.nguyen@daeunextier.com    created
    */
    private static String getRequestSignature(String data, String algorithm, String certificateName) {
        Blob signedKey  = Crypto.signWithCertificate(algorithm, Blob.valueOf(data), certificateName);
        String signatureBase64 = EncodingUtil.base64Encode(signedKey);
        return signatureBase64;
    }

    private static Map<String, String> setError(String type, Map<String, String> resultMap, String prefix, String reason) {
        //prefix
        resultMap.put('isSuccess', 'false');
        if(type == 'BatchKey') {
            resultMap.put('resultMsg', 'error^||^배치키 발급을 실패하였습니다. 실패사유 : ' + reason);
        } else if(type == 'Payment') {
            resultMap.put('resultMsg', 'error^||^결제를 실패하였습니다. 실패사유 : ' + reason);
        }
        resultMap.put('failReason', reason);
        return resultMap;
    }
    // 공용 유틸: JSON의 키 이름 바꾸기
    public static String renameJsonKey(String jsonStr, String fromKey, String toKey) {
        Map<String, Object> m = (Map<String, Object>) JSON.deserializeUntyped(jsonStr);
        if (m != null && m.containsKey(fromKey)) {
            Object v = m.remove(fromKey);
            m.put(toKey, v);
        }
        return JSON.serialize(m);
    }

    /**
     * @description : callout cancel payment
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Aug-14-2025
     * @param       :
     * @return      : Map<String, String>:
     * @modLogs:
        ver     date            author                              modification
        1.0     Aug-14-2025     thanhdang.nguyen@daeunextier.com    created
    */
    public static Map<String, Object> cancelPayment(PaymentCancelRequestWrapper requestWrapper) {
        Map<String, Object> cancelResult = new Map<String, Object>{
            'isSuccess'     => true,
            'message'       => ''
        };

        try {
            String jsonBody             = buildRequestBodySetDefaultValue(requestWrapper, 'CancelCard');
            HttpResponse response       = new KOR_IF_UTIL(IF_PAYMENT_CARD_CANCEL_ID).webCallout(null, null, jsonBody, null, 110000, true);
            PaymentCancelResponseWrapper responseWrapper = (PaymentCancelResponseWrapper) JSON.deserialize(response.getBody(), PaymentCancelResponseWrapper.class);
            cancelResult.put('message', response.getBody());

            // callout fail
            if (response.getStatusCode() != 200) {
                cancelResult.put('isSuccess', false);

            // callout success
            } else {
                cancelResult.put('message', responseWrapper.res_msg);

                // process fail
                if (responseWrapper.res_cd != '0000') {
                    cancelResult.put('isSuccess', false);
                } else {
                    cancelResult.put('mod_pcan_seq_no', responseWrapper.mod_pcan_seq_no);
                }
            }

            return cancelResult;
        } catch (Exception e) {
            throw e;
        }
    }

    /**
     * @description : cancel naver pay - Naver Pay
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Aug-20-2025
     * @param       :
     * @return      : Map<String, String>:
     * @modLogs:
        ver     date            author                              modification
        1.0     Aug-20-2025     thanhdang.nguyen@daeunextier.com    created
    */
    public static Map<String, Object> cancelNaverPay(NaverPayCancelingRequestWrapper requestWrapper) {
        Map<String, Object> cancelResult = new Map<String, Object>{
            'isSuccess'     => true,
            'message'       => ''
        };

        try {
            Map<String, List<String>> requestBodyParam  = requestWrapper.generateBodyParam();
            HttpResponse response                       = new KOR_IF_UTIL(IF_PAYMENT_NAVERPAY_CANCEL_ID).webCallout(null, null, null, requestBodyParam, 110000, true);
            Map<String, Object> responseWrapper         = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());

            // callout fail
            if (response.getStatusCode() != 200) {
                cancelResult.put('isSuccess', false);
                cancelResult.put('message', response.getBody());

            // callout success
            } else {
                if (responseWrapper.containsKey('HTTP_STATUS_CODE') && responseWrapper.get('HTTP_STATUS_CODE') != '200') {
                    responseWrapper = (Map<String, Object>) JSON.deserializeUntyped(JSON.serialize(responseWrapper.get('result')));
                }

                String cancelResultCode = String.valueOf(responseWrapper.get('code'));

                // canceling fail
                if (!cancelResultCode.equalsIgnoreCase(NAVERPAY_CANCELING_SUCCESS_CODE)) {
                    cancelResult.put('isSuccess', false);
                    cancelResult.put('message', responseWrapper.get('message'));

                // canceling success
                } else {
                    String bodyJson = JSON.serialize(responseWrapper.get('body'));
                    NaverPayCancelingResponseWrapper responseSuccessBodyWrapper = (NaverPayCancelingResponseWrapper) JSON.deserialize(bodyJson, NaverPayCancelingResponseWrapper.class);
                }
            }

            return cancelResult;
        } catch (Exception e) {
            throw e;
        }
    }

    /**
     * @description : virtual account refund
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Sep-05-2025
     * @param       :
     * @return      : Map<String, String>:
     * @modLogs:
        ver     date            author                              modification
        1.0     Sep-05-2025     thanhdang.nguyen@daeunextier.com    created
    */
    public static Map<String, Object> refundVirtualAccount(VirtualAccountRefundRequestWrapper requestWrapper) {
        Map<String, Object> refundResult = new Map<String, Object>{
            'isSuccess'     => true,
            'message'       => ''
        };

        try {
            String jsonBody                                 = buildRequestBodySetDefaultValue(requestWrapper, 'CancelVA_DEV');
            HttpResponse response                           = new KOR_IF_UTIL(IF_VIRTUAL_ACCOUNT_REFUND_KCP_004).webCallout(null, null, jsonBody, null, 110000, true);
            System.debug(response.getBody());
            VirtualAccountRefundResponseWrapper responseWrapper     = (VirtualAccountRefundResponseWrapper) JSON.deserialize(response.getBody(), VirtualAccountRefundResponseWrapper.class);

            // callout fail
            if (response.getStatusCode() != 200) {
                refundResult.put('isSuccess', false);
                refundResult.put('message', response.getBody());

            // callout success
            } else {
                refundResult.put('message', responseWrapper.res_msg);

                // process fail
                if (responseWrapper.res_cd != '0000') {
                    refundResult.put('isSuccess', false);
                }
            }

            return refundResult;
        } catch (Exception e) {
            throw e;
        }
    }

    //null일경우 s2문자열 반환
    public static String ifNull(String s1, String s2) {
        string result = s1;
        if (s1 == null || s1 == '') { result = s2; }
        return result;
    }

    /* ****************************************************************************************************************************************************** */
    /* ******************************************************************** INNER CLASS ********************************************************************* */
    /* ****************************************************************************************************************************************************** */

    //계좌검증 Wrapper
    public class ValidateAccountRequestWrapper {
        @AuraEnabled public String site_cd {get; set;}           // 가맹점 사이트코드
        @AuraEnabled public String kcp_cert_info {get; set;}     // NHN KCP 인증서정보
        @AuraEnabled public String pay_method {get; set;}        // 인증수단 고정값 : CERT:ACNT
        @AuraEnabled public String mod_type {get; set;}          // 인증유형 고정값 : STAU
        @AuraEnabled public String mod_sub_type {get; set;}      // 인증정보 유형 : MDSC02
        @AuraEnabled public String mod_depositor {get; set;}     // 예금주명 ex) 김테스트
        @AuraEnabled public String mod_bankcode {get; set;}      // 은행코드 ex) BK03
        @AuraEnabled public String mod_account {get; set;}       // 계좌번호
    }
    public class ValidateAccountResponseWrapper {
        @AuraEnabled public String res_cd {get; set;}            // 결과 코드
        @AuraEnabled public String res_msg {get; set;}           // 결과 메시지
        @AuraEnabled public String res_en_msg {get; set;}        // 영문 결과 메시지
        @AuraEnabled public String tno {get; set;}               // NHN KCP 거래번호
        @AuraEnabled public String app_time {get; set;}          // 처리시각
    }
    //Batchkey 발급 Wrapper
    public class BatchKeyRequestWrapper {
        @AuraEnabled public String site_cd           {get; set;}
        @AuraEnabled public String kcp_cert_info     {get; set;}
        @AuraEnabled public String pay_method        {get; set;}
        @AuraEnabled public String cust_ip           {get; set;}
        @AuraEnabled public String ordr_idxx         {get; set;}
        @AuraEnabled public String tx_type           {get; set;}
        @AuraEnabled public String card_no           {get; set;}
        @AuraEnabled public String card_taxno        {get; set;}
        @AuraEnabled public String card_expiry       {get; set;}
        @AuraEnabled public String group_id          {get; set;}
        @AuraEnabled public String sign_txtype       {get; set;}
    }

    public class BatchKeyResponseWrapper {
        @AuraEnabled public String res_msg               {get; set;}
        @AuraEnabled public String card_cd               {get; set;}
        @AuraEnabled public String batch_key             {get; set;}
        @AuraEnabled public String card_name             {get; set;}
        @AuraEnabled public String res_cd                {get; set;}
        @AuraEnabled public String card_bin_type_02      {get; set;}
        @AuraEnabled public String card_bank_cd          {get; set;}
        @AuraEnabled public String van_tx_id             {get; set;}
        @AuraEnabled public String card_bin_type_01      {get; set;}
        @AuraEnabled public String join_cd               {get; set;}
    }
    //FIT Wrapper
    public class BatchKeyFullResponseWrapper {
        @AuraEnabled public Boolean success;
        @AuraEnabled public String resultCode;
        @AuraEnabled public String resultMessage;
        @AuraEnabled public BatchKeyResponseWrapper resultData;
    }
    //Card Batchkey 결제 Wrapper
    public class PaymentCardRequestWrapper {
        @AuraEnabled public String site_cd           {get; set;} //가맹점 사이트코드
        @AuraEnabled public String kcp_cert_info     {get; set;} //인증서정보 고정값
        @AuraEnabled public String pay_method        {get; set;} //결제수단 고정값
        @AuraEnabled public String currency1         {get; set;} //거래 화폐 단위 설정 변수 고정값
        @AuraEnabled public String cust_ip           {get; set;} //요청자IP
        @AuraEnabled public Integer amount           {get; set;} //총 결제금액
        @AuraEnabled public Integer card_mny         {get; set;} //카드 결제 금액
        @AuraEnabled public String quota             {get; set;} //할부개월 수 고정값
        @AuraEnabled public String ordr_idxx         {get; set;} //주문번호
        @AuraEnabled public String good_name         {get; set;} //상품명
        @AuraEnabled public String buyr_name         {get; set;} //주문자 명
        @AuraEnabled public String buyr_mail         {get; set;} // 주문자 E-mail
        @AuraEnabled public String buyr_tel2         {get; set;} // 주문자 휴대폰번호
        @AuraEnabled public String card_tx_type      {get; set;} //카드 전문 유형 고정값
        @AuraEnabled public String bt_batch_key      {get; set;} //자동결제 배치키
        @AuraEnabled public String bt_group_id       {get; set;} //가맹점 그룹 아이디 고정값

        //일반 카드 결제 Param
        @AuraEnabled public String card_no           {get; set;} //일시결제 카드번호
        @AuraEnabled public String card_expiry       {get; set;} //일시결제 신용카드 유효기간
        @AuraEnabled public String card_taxno        {get; set;} //일시결제 신용카드인증정보 (생년월일, 사업자등록번호)
        @AuraEnabled public String good_cd           {get; set;} //상품코드
    }
    public class PaymentCardResponseWrapper {
        @AuraEnabled public String res_cd            {get; set;} // 결과 코드
        @AuraEnabled public String res_msg           {get; set;} // 결과 메시지
        @AuraEnabled public String res_en_msg        {get; set;} //영문 결과 메시지
        @AuraEnabled public String tno               {get; set;} // NHN KCP 거래번호
        @AuraEnabled public Integer amount           {get; set;} // 총 결제 금액
        @AuraEnabled public String card_cd           {get; set;} // 발급 카드사 코드
        @AuraEnabled public String card_name         {get; set;} // 결제건의  발급 카드사명
        @AuraEnabled public String card_no           {get; set;} // 결제건의 카드번호 (마스킹)
        @AuraEnabled public String app_no            {get; set;} // 결제승인번호
        @AuraEnabled public String app_time          {get; set;} // 처리시각
        @AuraEnabled public String noinf             {get; set;} // 결제건의 무이자할부
        @AuraEnabled public String quota             {get; set;} // 할부개월수
        @AuraEnabled public String card_mny          {get; set;} // 카드 결제 금액
        @AuraEnabled public String partcanc_yn       {get; set;} // 부분 취소 가능 여부
        @AuraEnabled public String card_bin_type_01  {get; set;} // 카드빈 타입
        @AuraEnabled public String card_bin_type_02  {get; set;} // 카드빈 타입
        @AuraEnabled public String acqu_cd           {get; set;} // 결제건의 매입사 코드
        @AuraEnabled public String acqu_name         {get; set;} // 결제건의 매입사명
        @AuraEnabled public String ordr_idxx         {get; set;} //주문번호

        //일반 카드 결제 Param
        @AuraEnabled public String pay_method        {get; set;} //결제수단
    }
    //FIT Wrapper
    public class PaymentCardFullResponseWrapper {
        @AuraEnabled public Boolean success;
        @AuraEnabled public String resultCode;
        @AuraEnabled public String resultMessage;
        @AuraEnabled public PaymentCardResponseWrapper resultData;
    }


    /**
     * request wrapper of IF_KCP_005 (Payment Cancellation)
     */
    public class PaymentCancelRequestWrapper {
        public String site_cd;
        public String kcp_cert_info;
        public String tno;
        public String mod_type;
        public String mod_mny;
        public String rem_mny;
        public String mod_desc;
        public String tax_flag;
        public String mod_tax_mny;
        public String mod_vat_mny;
        public String mod_free_mny;
        public String mod_ip;
        public String kcp_sign_data;
    }

    /**
     * response wrapper of IF_KCP_005 (Payment Cancellation)
     */
    public class PaymentCancelResponseWrapper {
        public String res_cd;
        public String res_msg;
        public String res_en_msg;
        public String tno;
        public String canc_time;
        public String mod_mny;
        public String rem_mny;
        public String mod_pcan_seq_no;
        public String card_mod_mny;
        public String coupon_mod_mny;
    }

    /**
     * request wrapper of IF_NPAY_001 (Naverpay Cancellation)
     */
    public class NaverPayCancelingRequestWrapper {
        public String paymentId;
        public String cancelAmount;
        public String cancelReason;
        public String cancelRequester;
        public String taxScopeAmount;
        public String taxExScopeAmount;
        public String xNaverClientId;
        public String xNaverClientSecret;
        public String xNaverPayChainId;

        public Map<String, List<String>> generateBodyParam() {
            Map<String, List<String>> requestBodyParam = new Map<String, List<String>>();
            requestBodyParam.put('paymentId',           new List<String>{ this.paymentId });
            requestBodyParam.put('cancelAmount',        new List<String>{ this.cancelAmount });
            requestBodyParam.put('cancelReason',        new List<String>{ this.cancelReason });
            requestBodyParam.put('cancelRequester',     new List<String>{ this.cancelRequester });
            requestBodyParam.put('taxScopeAmount',      new List<String>{ this.taxScopeAmount });
            requestBodyParam.put('taxExScopeAmount',    new List<String>{ this.taxExScopeAmount });
            requestBodyParam.put('xNaverClientId',      new List<String>{ this.xNaverClientId });
            requestBodyParam.put('xNaverClientSecret',  new List<String>{ this.xNaverClientSecret });
            requestBodyParam.put('xNaverPayChainId',    new List<String>{ this.xNaverPayChainId });

            return requestBodyParam;
        }
    }

    /**
     * response wrapper of IF_NPAY_001 (Naverpay Cancellation)
     */
    public class NaverPayCancelingResponseWrapper {
        public String paymentId;
        public String payHistId;
        public String primaryPayMeans;
        public String primaryPayCancelAmount;
        public String primaryPayRestAmount;
        public String npointCancelAmount;
        public String npointRestAmount;
        public String giftCardCancelAmount;
        public String giftCardRestAmount;
        public String discountCancelAmount;
        public String discountRestAmount;
        public String taxScopeAmount;
        public String taxExScopeAmount;
        public String taxScopeRestAmount;
        public String taxExScopeRestAmount;
        public String environmentDepositAmount;
        public String environmentDepositRestAmount;
        public String cancelYmdt;
        public String totalRestAmount;
        public String applyRestAmount;
    }

    //-----Naver Pay S--------//
    public class PaymentNaverPayRequestWrapper {
        @AuraEnabled public String recurrentId                          { get; set; } //자동결제 등록 번호
        @AuraEnabled public Integer totalPayAmount                      { get; set; } //총 결제 금액
        @AuraEnabled public Integer taxScopeAmount                      { get; set; } //과세 대상 금액
        @AuraEnabled public Integer taxExScopeAmount                    { get; set; } //면세 대상 금액
        @AuraEnabled public String productName                          { get; set; } //상품명
        @AuraEnabled public String productCount                         { get; set; } //상품 수량
        @AuraEnabled public String merchantPayId                        { get; set; } //결제번호/주문번호
        @AuraEnabled public String merchantPayTransactionKey            { get; set; } //결제 트랜잭션 번호 (필수값X)
        @AuraEnabled public String merchantUserId                       { get; set; } //사용자 키
        @AuraEnabled public String merchantExtraParameter               { get; set; } //에비 파라미터
        @AuraEnabled public String useCfmYmdt                           { get; set; } //이용 완료일(yyyymmdd)
        @AuraEnabled public String subMerchantName                      { get; set; } //하부 가맹점명
        @AuraEnabled public String subMerchantId                        { get; set; } //하부 가맹점 ID
        @AuraEnabled public String subMerchantBusinessNo                { get; set; } //하부 가맹점 사업자번호 (숫자 10자리)
        @AuraEnabled public String subMerchantPayId                     { get; set; } //하부 가맹점결제키
        @AuraEnabled public String subMerchantTelephoneNo               { get; set; } //하부 가맹점 대표 전화번호
        @AuraEnabled public String subMerchantCustomerServiceUrl        { get; set; } //하부 가맹점 고객 서비스 URL (https: prefix)
    }

    public class PaymentNaverPayFullResponseWrapper {
        @AuraEnabled public Boolean success;
        @AuraEnabled public String resultCode;
        @AuraEnabled public String resultMessage;
        @AuraEnabled public PaymentNaverPaySubResponseWrapper resultData;
    }
    public class PaymentNaverPaySubResponseWrapper {
        @AuraEnabled public String code;
        @AuraEnabled public String message;
        @AuraEnabled public PaymentNaverPayErrorResponseWrapper error;
        @AuraEnabled public PaymentNaverPayBodyResponseWrapper body;
    }
    public class PaymentNaverPayErrorResponseWrapper {
        @AuraEnabled public String type;
    }

    public class PaymentNaverPayBodyResponseWrapper {
        @AuraEnabled public String recurrentId;
        @AuraEnabled public String paymentId;
        @AuraEnabled public PaymentNaverPayDetailResponseWrapper detail;
    }
    public class PaymentNaverPayDetailResponseWrapper {
        @AuraEnabled public String paymentId                        { get; set; } //네이버페이 결제번호
        @AuraEnabled public String payHistId                        { get; set; } //네이버페이 결제 이력 번호
        @AuraEnabled public String merchantId                       { get; set; } //가맹점 아이디 (가맹점센터 로그인 아이디)
        @AuraEnabled public String merchantName                     { get; set; } //가맹점명
        @AuraEnabled public String merchantPayKey                   { get; set; } //가맹점의 결제번호
        @AuraEnabled public String merchantPayTransactionKey        { get; set; } //가맹점의 결제 트랜잭션 번호 또는 주문 트랜잭션 번호
        @AuraEnabled public String merchantUserKey                  { get; set; } //가맹점의 사용자 키
        @AuraEnabled public String admissionTypeCode                { get; set; } //결제승인 유형
        @AuraEnabled public String admissionYmdt                    { get; set; } //결제/취소 일시
        @AuraEnabled public String tradeConfirmYmdt                 { get; set; } //거래 완료 일시
        @AuraEnabled public String admissionState                   { get; set; } //결체/취소 시도에 따른 최종결과
        @AuraEnabled public String totalPayAmount                   { get; set; } //총 결제/취소 금액
        @AuraEnabled public String primaryPayAmount                 { get; set; } //주 결제 수단 결제/취소 금액
        @AuraEnabled public String npointPayAmount                  { get; set; } //네이버페이 포인트/머니 결제 금액
        @AuraEnabled public String giftCardPayAmount                { get; set; } //기프트카드 결제/취소 금액
        @AuraEnabled public String taxScopeAmount                   { get; set; } //과세 결제/취소 금액
        @AuraEnabled public String taxExScopeAmount                 { get; set; } //면세 결제/취소 금액
        @AuraEnabled public String environmentDepositAmount         { get; set; } //컵 보증금 결제/취소 금액
        @AuraEnabled public String primaryPayMeans                  { get; set; } //주 결제수단 CARD, BANK
        @AuraEnabled public String cardCorpCode                     { get; set; } //주 결제 수단 카드사
        @AuraEnabled public String cardNo                           { get; set; } //일부 마스킹 된 신용카드 번호
        @AuraEnabled public String cardAuthNo                       { get; set; } //카드승인번호
        @AuraEnabled public String cardInstCount                    { get; set; } //할부 개월 수
        @AuraEnabled public String usedCardPoint                    { get; set; } //카드사 포인트 사용 유무
        @AuraEnabled public String bankCorpCode                     { get; set; } //주 결제 수단 은행
        @AuraEnabled public String bankAccountNo                    { get; set; } //일부 마스킹 된 게좌 번호
        @AuraEnabled public String productName                      { get; set; } //상품명
        @AuraEnabled public String settleExpected                   { get; set; } //정산 예정 금액, 결제 수수료 금액 완료 여부
        @AuraEnabled public String settleExpectAmount               { get; set; } //정산 예정 금액
        @AuraEnabled public String payCommissionAmount              { get; set; } //결제 수수료 금액
        @AuraEnabled public String extraDeduction                   { get; set; } //도서/공연/영화 소득공제 여부
        @AuraEnabled public String useCfmYmdt                       { get; set; } //이용 완료일(yyyymmdd)
        @AuraEnabled public String merchantExtraParameter           { get; set; } //가맹점 자체적으로 추가 구분값으로 활용 가능한 별도의 예비 필드
    }
    //-----Naver Pay E--------//

    /**
     * request wrapper of IF_KCP_004 (Virtual Account Refund)
     */
    public class VirtualAccountRefundRequestWrapper {
        public String site_cd;
        public String kcp_cert_info;
        public String kcp_sign_data;
        public String mod_type;
        public String mod_sub_type;
        public String mod_comp_type;
        public String tno;
        public String mod_depositor;
        public String mod_account;
        public String mod_bankcode;
        public String mod_desc;
        public String mod_mny;
        public String rem_mny;
        public String tax_flag;
        public String mod_tax_mny;
        public String mod_vat_mny;
        public String mod_free_mny;
        public String mod_ip;
        public String vcnt_tx_id;
    }

    /**
     * response wrapper of IF_KCP_004 (Virtual Account Refund)
     */
    public class VirtualAccountRefundResponseWrapper {
        public String res_cd;
        public String res_msg;
        public String res_en_msg;
        public String tno;
    }
}