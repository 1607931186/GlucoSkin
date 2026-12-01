import WebKit

enum PatientOverviewLayout {
    static var userScript: WKUserScript {
        WKUserScript(source: source, injectionTime: .atDocumentEnd, forMainFrameOnly: true, in: .defaultClient)
    }

    // Vue 路由在同一份文档内切换。样式常驻，作用域限于患者概况组件。
    private static let source = #"""
    (() => {
        if (location.origin !== 'https://www.gluco.com.cn') return;

        const style = document.createElement('style');
        style.textContent = `
            @media screen and (max-width: 1024px) {
                .page[data-v-75808f54] > .panel[data-v-b0df2858] {
                    position: static;
                    width: 100%;
                    display: flex;
                    flex-wrap: wrap;
                    margin-block-end: 12px;
                }

                .page[data-v-75808f54] > .panel[data-v-b0df2858] > div {
                    flex: 1 0 auto;
                    padding-inline: 8px;
                }

                .page[data-v-75808f54] > .footer {
                    width: 100%;
                    flex-wrap: wrap;
                    gap: 8px;
                }

                .page[data-v-75808f54] > .footer .el-button + .el-button {
                    margin-left: 0;
                }

                .page[data-v-75808f54] > .footer .divider {
                    display: none;
                }

                .page[data-v-75808f54] > .card {
                    width: 100%;
                }

                .page[data-v-75808f54] .consultation[data-v-75808f54] {
                    position: static;
                    margin-block-start: 8px;
                }

                .page[data-v-75808f54] > .card .el-descriptions {
                    width: 100% !important;
                }

                .page[data-v-75808f54] > .card .el-descriptions__body tr {
                    display: grid;
                    grid-template-columns: repeat(auto-fit, minmax(min(100%, 12em), 1fr));
                    gap: 4px 12px;
                }

                .page[data-v-75808f54] .device-panel[data-v-75808f54] {
                    flex-wrap: wrap;
                    gap: 12px 20px;
                }

                .page[data-v-75808f54] .device-panel :is(.device-left, .device-right)[data-v-75808f54] {
                    flex: 1 1 20em;
                    min-width: 0;
                    border-right: 0;
                }

                .page[data-v-75808f54] .device-panel .device-left[data-v-75808f54] {
                    flex-wrap: wrap;
                    justify-content: flex-start;
                    gap: 8px 12px;
                }

                .page[data-v-75808f54] .device-panel .device-glu-info[data-v-75808f54] {
                    flex: 1 1 6em;
                    margin-right: 0 !important;
                    overflow-wrap: anywhere;
                }

                .page[data-v-75808f54] .device-panel .device-right > .el-row--flex {
                    flex-wrap: wrap;
                    gap: 0 12px;
                }

                .page[data-v-75808f54] .device-panel .device-right > .el-row--flex > div {
                    width: auto !important;
                }

                .page[data-v-75808f54] :is(.alert-item, .last-alert)[data-v-75808f54] {
                    flex-wrap: wrap;
                    justify-content: flex-start;
                    gap: 4px 12px;
                }

                .page[data-v-75808f54] :is(.alert-item, .last-alert)[data-v-75808f54] > div {
                    flex: 0 1 auto;
                    width: auto !important;
                    overflow-wrap: anywhere;
                }

                .page[data-v-75808f54] .alert-item[data-v-75808f54] > .el-button {
                    width: auto !important;
                }
            }
        `;
        document.head.append(style);
    })();
    """#
}
