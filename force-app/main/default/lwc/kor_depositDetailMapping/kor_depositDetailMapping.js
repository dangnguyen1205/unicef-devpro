/**
 * @description : [Bank Deposit Details] Gift Mapping
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Sep-18-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Sep-18-2025     thanhdang.nguyen@daeunextier.com    created
 */
import { LightningElement, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import { gql, graphql } from "lightning/uiGraphQLApi";
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import { refreshApex } from "@salesforce/apex";
import LightningConfirm from 'lightning/confirm';

// helper
import { labels } from "./helper/labels.js";
import { getErrorMessage, dispatchToast } from './helper/toast.js';
// dispatchToast(this.labels.lbSuccess, 'getErrorMessage(error)', null, 'success', 'dismissible', this); // dismissible, pester, sticky

// apex
import doDeposit from '@salesforce/apex/KOR_DepositDetailMappingCtrl.doDeposit';
import searchOpportunity from '@salesforce/apex/KOR_DepositDetailMappingCtrl.searchOpportunity';

// const OPPORTUNITY_GRAPHQL_QUERY_STRING = gql`
//     query getOpportunity($searchString: String) {
//         uiapi {
//             query {
//                 Opportunity(
//                     where: {
//                         KOR_Donation_Id__c: { eq: $searchString },
//                     },
//                     first: 1,
//                 ) {
//                     edges {
//                         node {
//                             Id
//                             Name {
//                                 value
//                                 displayValue
//                             }
//                             npe03__Recurring_Donation__c {
//                                 value
//                                 displayValue
//                             }
//                             KOR_Gift_Date__c {
//                                 value
//                                 displayValue
//                             }
//                             CloseDate {
//                                 value
//                                 displayValue
//                             }
//                             npsp__Primary_Contact__c {
//                                 value
//                                 displayValue
//                             }
//                             Amount {
//                                 value
//                                 displayValue
//                             }
//                             StageName {
//                                 value
//                                 displayValue
//                             }
//                             KOR_Billing_Result_Code__c {
//                                 value
//                                 displayValue
//                             }
//                             CampaignId {
//                                 value
//                                 displayValue
//                             }
//                             Campaign {
//                                 Name { value }
//                             }
//                             npsp__Primary_Contact__r {
//                                 Name { value }
//                             }
//                             npe03__Recurring_Donation__r {
//                                 Name { value }
//                             }
//                         }
//                     }
//                 }
//             }
//         }
//     }
// `;

// schema
import OPPORTUNITY_OBJECT             from '@salesforce/schema/Opportunity';
import NAME_FIELD                     from '@salesforce/schema/Opportunity.Name';
import STAGE_NAME_FIELD               from '@salesforce/schema/Opportunity.StageName';
import RECURRING_DONATION_FIELD       from '@salesforce/schema/Opportunity.npe03__Recurring_Donation__c';
import GIFT_DATE_FIELD                from '@salesforce/schema/Opportunity.KOR_Gift_Date__c';
import CLOSE_DATE_FIELD               from '@salesforce/schema/Opportunity.CloseDate';
import PRIMARY_CONTACT_FIELD          from '@salesforce/schema/Opportunity.npsp__Primary_Contact__c';
import AMOUNT_FIELD                   from '@salesforce/schema/Opportunity.Amount';
import BILLING_RESULT_CODE_FIELD      from '@salesforce/schema/Opportunity.KOR_Billing_Result_Code__c';
import CAMPAIGN_ID_FIELD              from '@salesforce/schema/Opportunity.CampaignId';

const OPPORTYNITY_FORM_FIELDS = [
    NAME_FIELD,
    STAGE_NAME_FIELD,
    RECURRING_DONATION_FIELD,
    GIFT_DATE_FIELD,
    CLOSE_DATE_FIELD,
    PRIMARY_CONTACT_FIELD,
    AMOUNT_FIELD,
    BILLING_RESULT_CODE_FIELD,
    CAMPAIGN_ID_FIELD
];

const OPPORTYNITY_FORM_RELATION_FIELDS = [
    'Campaign',
    'npsp__Primary_Contact__r',
    'npe03__Recurring_Donation__r',
];

export default class Kor_depositDetailMapping extends LightningElement {
    /* ******************************************************************************************************************************************************* */
    /* ********************************************************************* PROPERTIES ********************************************************************** */
    /* ******************************************************************************************************************************************************* */

    labels = labels;
    stateParameters = {};
    donationId = '';
    searchString;
    opportunity = {};
    isSearchPerformed = false;
    showSpinner = false;
    isRecordLoad = false;
    foundOpportunities = [];
    opportunityAmount;
    opportunityStage;

    get variables() {
        return this.searchString ? { searchString: this.searchString } : undefined;
    }

    get messageNoData() {
        return this.isSearchPerformed ? this.labels.msgNoRecordFound : '';
    }

    get isValidToDeposit() {
        const isAmountValid = this.stateParameters.amount && parseFloat(this.stateParameters.amount) === this.opportunityAmount;
        const isStageNameValid = this.opportunityStage === 'Pledged' || this.opportunityStage === 'Closed Lost';

        return !(isAmountValid && isStageNameValid);
    }

    // get state parameter from site url
    @wire(CurrentPageReference)
    getStateParameters(currentPageReference) {
        if (currentPageReference) {
            const state = currentPageReference.state;
            this.stateParameters = {
                amount: state.amount,
                depositor: state.depositor,
                timestamp: state.timestamp,
                giftKey: state.giftKey,
                sfToken: state.sfToken,
            };
        }
    }

    // search opptunity
    // @wire(graphql, { query: OPPORTUNITY_GRAPHQL_QUERY_STRING, variables: '$variables' })
    // getOpportunity(result) {
    //     this.opportunityGraphQL = result;
    //     const { data, errors } = result;

    //     try {
    //         if (data) {
    //             this.foundOpportunities = data.uiapi.query.Opportunity.edges;

    //             if (this.foundOpportunities.length === 1) {
    //                 OPPORTYNITY_FORM_FIELDS.forEach((field) => {
    //                     const displayValue = this.foundOpportunities[0].node[field.fieldApiName].displayValue;
    //                     const rawValue = this.foundOpportunities[0].node[field.fieldApiName].value;
    //                     const value = displayValue || rawValue;

    //                     this.opportunity[field.fieldApiName] = Object.assign(this.opportunity[field.fieldApiName] || {}, {value});
    //                 });

    //                 OPPORTYNITY_FORM_RELATION_FIELDS.forEach((field) => {
    //                     const value = this.foundOpportunities[0].node[field]?.Name?.value;
    //                     this.opportunity[field] = Object.assign(this.opportunity[field] || {}, {value});
    //                 });

    //                 this.opportunityAmount = this.foundOpportunities[0].node.Amount.value;
    //                 this.opportunityStage = this.foundOpportunities[0].node.StageName.value;
    //                 this.opportunity.Id = this.foundOpportunities[0].node.Id;

    //             // no record found
    //             } else {
    //                 this.foundOpportunities = [];
    //             }
    //         } else if (errors) {
    //             const errorTitle = errors[0].errorType;
    //             const errorMessage = errors[0].error[0].message;
    //             dispatchToast(errorTitle, errorMessage, null, 'error', 'dismissible', this);
    //         }
    //     } catch (error) {
    //         dispatchToast(this.labels.lbError, getErrorMessage(error), null, 'error', 'dismissible', this);
    //     } finally {
    //         this.showSpinner = false;
    //     }
    // };

    // get opportunity object info
    @wire(getObjectInfo, { objectApiName: OPPORTUNITY_OBJECT })
    getOpportunityObjectInfo({ data, error }) {
        if (error) {
            dispatchToast(this.labels.lbError, getErrorMessage(error), null, 'error', 'dismissible', this);
        } else if (data) {
            this.opportunity = Object.fromEntries(
                OPPORTYNITY_FORM_FIELDS.map((field) => {
                    const key = field.fieldApiName;
                    const label = data.fields[field.fieldApiName]?.label || field.fieldApiName;
                    return [key, { label }];
            }));
        }
    };

    /* ****************************************************************************************************************************************************** */
    /* ********************************************************************** METHOODS ********************************************************************** */
    /* ****************************************************************************************************************************************************** */

    async handleDeposit(event) {
        try {
            // confirm deposit
            const isDepositConfirmed = await LightningConfirm.open({
                variant: 'header',
                message: this.labels.msgConfirmDeposit,
                theme: 'alt-inverse',
            });

            if (!isDepositConfirmed) {
                return;
            }

            // perform deposit
            this.showSpinner = true;
            await doDeposit({ giftId: this.opportunity.Id, giftKey: this.stateParameters.giftKey, sfToken: this.stateParameters.sfToken });
            dispatchToast(this.labels.lbErSuccessror, this.labels.msgDepositSuccessful, null, 'success', 'dismissible', this);
            // refreshApex(this.opportunityGraphQL);
            this.handleSearchDonation();
        } catch (error) {
            dispatchToast(this.labels.lbError, getErrorMessage(error), null, 'error', 'dismissible', this);
        } finally {
            this.showSpinner = false;
        }
    }

    handleKeyUp(event) {
        const isEnterKey = event.keyCode === 13;

        // do search when user hit enter key
        if (isEnterKey) {
            this.handleSearchDonation();
        }
    }

    async handleSearchDonation() {
        try {
            const donationIdInput = this.refs.donationId;
            this.donationId = donationIdInput.value.trim();

            if (!this.donationId || this.donationId.length < 2) {
                donationIdInput.setCustomValidity(this.labels.msgSearchStringLengthValidation);
                donationIdInput.reportValidity();
                return;
            } else {
                this.isSearchPerformed = true;
                donationIdInput.setCustomValidity('');
                donationIdInput.reportValidity();
            }

            this.showSpinner = true;

            this.foundOpportunities = await searchOpportunity({ donationId: this.donationId });

            if (this.foundOpportunities.length === 1) {
                OPPORTYNITY_FORM_FIELDS.forEach((field) => {
                        const value = this.foundOpportunities[0][field.fieldApiName];
                        this.opportunity[field.fieldApiName] = Object.assign(this.opportunity[field.fieldApiName] || {}, {value});
                    });

                    OPPORTYNITY_FORM_RELATION_FIELDS.forEach((field) => {
                        const value = this.foundOpportunities[0][field]?.Name;
                        this.opportunity[field] = Object.assign(this.opportunity[field] || {}, {value});
                    });

                    this.opportunityAmount = this.foundOpportunities[0].Amount;
                    this.opportunityStage = this.foundOpportunities[0].StageName;
                    this.opportunity.Id = this.foundOpportunities[0].Id;

            }
        } catch (error) {
            dispatchToast(this.labels.lbError, getErrorMessage(error), null, 'error', 'dismissible', this);
        } finally {
            this.showSpinner = false;
        }
    }

    /**
     * search with graphql
     */
    // async handleSearchDonation() {
    //     try {
    //         const donationIdInput = this.refs.donationId;
    //         this.donationId = donationIdInput.value.trim();

    //         if (!this.donationId || this.donationId.length < 2) {
    //             donationIdInput.setCustomValidity(this.labels.msgSearchStringLengthValidation);
    //             donationIdInput.reportValidity();
    //             return;
    //         } else {
    //             this.isSearchPerformed = true;
    //             donationIdInput.setCustomValidity('');
    //             donationIdInput.reportValidity();
    //         }

    //         this.showSpinner = true;
    //         this.searchString = this.donationId;
    //         refreshApex(this.opportunityGraphQL);
    //     } catch (error) {
    //         dispatchToast(this.labels.lbError, getErrorMessage(error), null, 'error', 'dismissible', this);
    //     }
    // }

}