/**
 * @description : controller for LWC.kor_outboundCallMonitoringForm
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Oct-28-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Oct-28-2025     thanhdang.nguyen@daeunextier.com    created
 */
public with sharing class KOR_OutboundCallMonitoringFormCtrl {

    private static final List<String> FBA_CAMPAIGN_TYPES = new List<String>{
        'TMDC0054'
    };

    private static final List<String> ON_HOLD_CAMPAIGN_TYPES = new List<String>{
        'TMDC0011',
        'TMDC0013',
        'TMDC0017'
    };

    private static final String EVALUATION_FORM_OUTBOUND_FBA        = 'Outbound - FBA';
    private static final String EVALUATION_FORM_OUTBOUND_ON_HOLD    = 'Outbound - On-hold';
    private static final String EVALUATION_FORM_OUTBOUND_OTHERS     = 'Outbound - Others';

    /**
     * @description : init data
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Oct-28-2025
     * @param       :
     * @return      :
     * @modLogs:
        ver     date            author                              modification
        1.0     Oct-28-2025     thanhdang.nguyen@daeunextier.com    created
    */
    @AuraEnabled
    public static Map<String, Object> initData(Id recordId) {
        try {
            String evaluationFormType;
            List<Case> cs = [SELECT Id                                              // retrieve current record
                                ,sescore__Campaign__r.KOR_TM_Outbound_Type__c
                                ,KOR_Evaluation_Date__c
                                ,KOR_Evaluator__r.Name
                                ,Owner.Name
                                ,KOR_Evaluation_Comments__c
                                ,KOR_Evaluation_Improvement__c
                                ,sescore__Campaign__r.Name
                                ,ContactPhone
                                ,KOR_ru_Evaluation_Total_Score__c
                            FROM Case
                            WHERE Id = :recordId
                            LIMIT 1];

            // resolve evaluation form type
            if (FBA_CAMPAIGN_TYPES.contains(cs[0].sescore__Campaign__r.KOR_TM_Outbound_Type__c)) {
                evaluationFormType = EVALUATION_FORM_OUTBOUND_FBA;

            } else if (ON_HOLD_CAMPAIGN_TYPES.contains(cs[0].sescore__Campaign__r.KOR_TM_Outbound_Type__c)) {
                evaluationFormType = EVALUATION_FORM_OUTBOUND_ON_HOLD;

            } else { // other campaign type or no campaign
                evaluationFormType = EVALUATION_FORM_OUTBOUND_OTHERS;
            }

            Map<String, Object> initData = new Map<String, Object>{
                'evaluationFormMetadata' => getEvaluationFormMetadata(evaluationFormType, recordId),
                'cs'                    => cs[0]
            };

            return initData;
        } catch (Exception e) {
            throw new KOR_OutboundCallMonitoringFormCtrlException(e.getMessage(), e);
        }
    }

    /**
     * @description : get evaluationForm metadata
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Oct-28-2025
     * @param       :
     * @return      :
     * @modLogs:
        ver     date            author                              modification
        1.0     Oct-28-2025     thanhdang.nguyen@daeunextier.com    created
    */
    private static List<KOR_Evaluation_Form__c> getEvaluationFormMetadata(String evaluationFormType, Id caseId) {
        List<KOR_Evaluation_Form__c> evaluationForms = [SELECT Id
                                                            ,KOR_Main_Category__c
                                                            ,KOR_Evaluation_No__c
                                                            ,KOR_Evaluation_Items__c
                                                            ,KOR_Evaluation_Details__c

                                                            ,(SELECT Id
                                                                ,KOR_Points_Allocation__c
                                                                ,KOR_Evaluation_Items__c
                                                                ,KOR_Evaluation_Form__r.KOR_Evaluation_No__c
                                                                ,KOR_Evaluation_Form__r.KOR_Evaluation_Items__c
                                                                ,KOR_Evaluation_Form__r.KOR_Evaluation_Details__c

                                                                ,(SELECT Id, KOR_Points__c, KOR_Comment__c
                                                                FROM Evaluation_Points__r
                                                                WHERE KOR_Case__c = :caseId
                                                                LIMIT 1)
                                                            FROM Evaluation_Form_Items__r
                                                            ORDER BY KOR_Points_Allocation__c DESC)

                                                        FROM KOR_Evaluation_Form__c
                                                        WHERE KOR_Type__c = :evaluationFormType
                                                        ORDER BY KOR_Table_No__c NULLS LAST, KOR_Evaluation_No__c];

        return evaluationForms;
    }

    /**
     * @description : get evaluationForm metadata
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Oct-29-2025
     * @param       :
     * @return      :
     * @modLogs:
        ver     date            author                              modification
        1.0     Oct-29-2025     thanhdang.nguyen@daeunextier.com    created
    */
    @AuraEnabled
    public static void saveEvaluation(List<KOR_Evaluation_Points__c>  evaluationPoints, Case caseToUpsert) {
        try {
            caseToUpsert.KOR_Evaluator__c       = UserInfo.getUserId();
            caseToUpsert.KOR_Evaluation_Date__c = Date.today();

            upsert caseToUpsert;
            upsert evaluationPoints;
        } catch (Exception e) {
            throw new KOR_OutboundCallMonitoringFormCtrlException(e.getMessage(), e);
        }
    }

    /**
     * custom exception
     */
    public class KOR_OutboundCallMonitoringFormCtrlException extends Exception {}
}