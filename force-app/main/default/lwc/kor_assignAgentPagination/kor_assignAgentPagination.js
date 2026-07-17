/**
 * @description : pagination
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Jane-08-2026
 * @modLogs:
    ver     date            author                              modification
    1.0     Jane-08-2026    thanhdang.nguyen@daeunextier.com    created
 */
import { LightningElement, api, track } from 'lwc';
import nodata from './noDataIllustration.html';
import pagination from './kor_assignAgentPagination.html';


export default class Kor_assignAgentPagination extends LightningElement {
    /* ******************************************************************************************************************************************************* */
    /* ********************************************************************* PROPERTIES ********************************************************************** */
    /* ******************************************************************************************************************************************************* */

    @api totalRows = 0;
    @api numOfRowsPerPage = 10;
    @api currentPage = 1;
    @api showNoData = false;
    noDataMessage = "No records found.";

    currentPageDraft;

    /* ******************************************************************************************************************************************************* */
    /* ****************************************************************** GETTERS & SETTERS ****************************************************************** */
    /* ******************************************************************************************************************************************************* */

    get totalPages() {
        return Math.ceil(parseInt(this.totalRows) / parseInt(this.numOfRowsPerPage));
    }

    get pageList() {
        const pageList = [...Array(this.totalPages)].map((_, index) => index + 1);
        return pageList;
    }

    get disableNextButton() {
        return this.currentPage === this.totalPages;
    }

    get disablePreviousButton() {
        return this.currentPage === 1;
    }

    get showPaging() {
        return this.totalPages > 1;
    }

    /* ****************************************************************************************************************************************************** */
    /* ********************************************************************** METHOODS ********************************************************************** */
    /* ****************************************************************************************************************************************************** */

    render() {
        return this.showNoData ? nodata : pagination;
    }

    connectedCallback() {
        this.currentPage = parseInt(this.currentPage);
        document.addEventListener('click', this.hidePagePicker.bind(this));
    }

    handlePrevious(event) {
        try {
            this.currentPage = Math.max(this.currentPage - 1, 1);
            this.loadPageData(this.currentPage);
        } catch (error) {
            alert(error.message);
        }
    }

    handleNext(event) {
        try {
            this.currentPage = Math.min(this.currentPage + 1, this.totalPages);
            this.loadPageData(this.currentPage);
        } catch (error) {
            alert(error.message);
        }
    }

    handlePageNumberDecrease() {
        try {
            this.currentPageDraft = Math.max(this.currentPageDraft - 1, 1);
        } catch (error) {
            alert(error.message);
        }
    }

    handlePageNumberIncrease() {
        try {
            this.currentPageDraft = Math.min(this.currentPageDraft + 1, this.totalPages);
        } catch (error) {
            alert(error.message);
        }
    }

    handlePageChangeManually(event) {
        try {
            this.currentPageDraft = event.detail.value;
        } catch (error) {
            alert(error.message);
        }
    }

    handleGoToPage(event) {
        try {
            // value is empty or 0, or 0.x... return page 1
            this.currentPageDraft = parseInt(this.currentPageDraft) ? parseInt(this.currentPageDraft) : 1;
            this.currentPageDraft = (this.currentPageDraft > this.totalPages) ? this.totalPages : this.currentPageDraft;
            this.currentPageDraft = (this.currentPageDraft < 1) ? 1 : this.currentPageDraft;

            if (this.currentPageDraft !== this.currentPage) {
                this.loadPageData(this.currentPageDraft);
            }

            this.currentPage = this.currentPageDraft;
            this.hidePagePicker();
        } catch (error) {
            alert(error.message);
        }
    }

    loadPageData(page) {
        try {
            const event = new CustomEvent('pagechange', {
                detail: { page }
            });

            this.dispatchEvent(event);
        } catch (error) {
            alert(error.message);
        }
    }

    // open page picker popover
    openPagePicker(event) {
        event.stopPropagation();
        const pagePicker = this.refs.pagepicker;

        if (pagePicker) {
            this.currentPageDraft = this.currentPage;
            pagePicker.style.display = "block";
        }
    }

    // hide page picker popover
    hidePagePicker() {
        const pagePicker = this.refs.pagepicker;

        if (pagePicker) {
            pagePicker.style.display = "none";
        }
    }

    // don't hide page picker when click within
    handlePagePickerClick(event) {
        event.stopPropagation();
    }
}