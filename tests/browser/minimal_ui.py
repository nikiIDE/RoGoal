#!/usr/bin/env python3
"""Compact window, neutral chrome, theme migration, and English UI regressions."""
from __future__ import annotations
from playwright.sync_api import sync_playwright, expect
from smoke import launch_options
from built_renderer import mount_built, replace_code


def inside_viewport(page, selector):
    item = page.locator(selector)
    expect(item).to_be_visible()
    bounds = item.bounding_box()
    view = page.viewport_size
    assert bounds['width'] > 0 and bounds['height'] > 0, selector
    assert bounds['x'] >= -1 and bounds['y'] >= -1, (selector, bounds)
    assert bounds['x'] + bounds['width'] <= view['width'] + 1, (selector, bounds)
    assert bounds['y'] + bounds['height'] <= view['height'] + 1, (selector, bounds)


def test_compact_chrome(page):
    for width, height in ((1080, 700), (1000, 620), (840, 540), (720, 504)):
        page.set_viewport_size({'width': width, 'height': height})
        mount_built(page, offline=True)
        expect(page.locator('body')).to_have_attribute('data-theme', 'void')
        expect(page.locator('#welcomeTitle')).to_have_text('Connect to Roblox Studio')
        for selector in ('#pairingCard', '#copyCode', '#layoutToggle', '#themeToggle', '#sessionToggle'):
            inside_viewport(page, selector)
        assert page.evaluate('document.documentElement.scrollWidth <= innerWidth')
        page.locator('#dashboardCompose').click()
        expect(page.locator('#quickApplyConfirm')).to_be_disabled()
        for selector in ('#quickApplyDialog', '#quickApplyConfirm', '.qa-close'):
            inside_viewport(page, selector)
        page.keyboard.press('Escape')
        page.locator('#themeToggle').click()
        inside_viewport(page, '#themePanel')
        expect(page.locator('#themeOptions button').first).to_contain_text('Void')
        assert 'Discord' not in page.locator('#themePanel').inner_text()
        page.keyboard.press('Escape')
        # Fresh page content must not accumulate listeners from previous mounts.
        page.goto('about:blank')


def test_theme_preference_migration(page):
    for stored, expected in (('discord', 'cursor'), ('obsidian', 'obsidian'), ('midnight', 'midnight'), ('__proto__', 'void'), ('studio', 'void')):
        mount_built(page, offline=True, preferences={
            'cursor-bridge-theme': stored,
            'cursor-bridge-code-theme': stored,
        })
        expect(page.locator('body')).to_have_attribute('data-theme', expected)
        assert page.evaluate("localStorage.getItem('cursor-bridge-theme')") == expected
        code_theme = 'auto' if stored == '__proto__' else 'studio' if stored == 'studio' else expected
        assert page.evaluate("localStorage.getItem('cursor-bridge-code-theme')") == code_theme
        page.locator('#themeToggle').click()
        expect(page.locator('#codeThemeSetting')).to_have_value(code_theme)
        assert 'Discord' not in page.locator('body').inner_text()
        page.goto('about:blank')


def test_compact_split_and_layout(page):
    page.set_viewport_size({'width': 840, 'height': 540})
    mount_built(page)
    expect(page.locator('#openOrganization')).to_be_visible()
    page.evaluate("window.__emitServer({type:'status',status:{connected:true,ready:true,protocolVersion:2,projectExport:false,pluginVersion:'0.5.0',placeKey:'100-200',placeName:'Sample Place'}})")
    page.locator('#railProjectContext').click()
    expect(page.locator('#pluginHelp')).to_contain_text('v0.5.0')
    expect(page.locator('#exportProjectMarkdown')).to_be_disabled()
    page.evaluate("window.__emitServer({type:'status',status:{connected:true,ready:true,protocolVersion:2,projectExport:true,pluginVersion:'0.6.1',placeKey:'100-200',placeName:'Sample Place'}})")
    expect(page.locator('#pluginHelp')).to_be_hidden()
    expect(page.locator('#exportProjectMarkdown')).to_be_enabled()
    page.keyboard.press('Escape')
    expect(page.locator('#tabs')).to_be_hidden()
    assert page.locator('.activity-rail button').count() == 7
    for node in page.locator('.tree-class svg').all():
        expect(node).to_have_attribute('stroke', 'currentColor')
    page.locator('.tree-row[data-id="s1"] .tree-name').click()
    page.locator('#splitEditor').click()
    inside_viewport(page, '#secondaryPane')
    for selector in ('#splitEditor', '#openStudio', '#viewBackups', '#closeSecondary'):
        inside_viewport(page, selector)
    replace_code(page, 'secondaryMonacoHost', 'print("COMPACT_EDIT")')
    page.wait_for_function('window.__outbound.length === 1')
    assert page.evaluate('window.__outbound[0].id') == 's1'
    expect(page.locator('#monacoHost .view-lines')).to_contain_text('COMPACT_EDIT')
    page.locator('#layoutToggle').click()
    page.locator('#dockRight').click()
    page.keyboard.press('Escape')
    expect(page.locator('body')).to_have_attribute('data-sidebar-side', 'right')
    for selector in ('#explorerPane', '#secondaryPane', '#splitEditor'):
        inside_viewport(page, selector)
    page.locator('#layoutToggle').click()
    page.locator('#resetLayout').click()
    page.keyboard.press('Escape')
    expect(page.locator('#secondaryPane')).to_be_hidden()
    expect(page.locator('#monacoHost .view-lines')).to_contain_text('COMPACT_EDIT')
    assert round(page.locator('#explorerPane').bounding_box()['width']) == 248
    assert page.evaluate('window.__outbound.length') == 1


def test_clamped_sidebar_resize(page):
    page.set_viewport_size({'width': 840, 'height': 540})
    mount_built(page, preferences={
        'cursor-bridge-workspace-v1': '{"sidebarWidth":460}'
    })
    before = page.locator('#explorerPane').bounding_box()['width']
    assert before < 460
    handle = page.locator('#resizeDivider').bounding_box()
    page.mouse.move(handle['x'] + handle['width']/2, handle['y'] + 60)
    page.mouse.down()
    page.mouse.move(handle['x'] + handle['width']/2 - 25, handle['y'] + 60, steps=5)
    page.mouse.up()
    after = page.locator('#explorerPane').bounding_box()['width']
    assert before - after > 20, (before, after)
    page.locator('#resizeDivider').focus()
    page.keyboard.press('ArrowLeft')
    assert page.locator('#explorerPane').bounding_box()['width'] < after - 10



def test_workspace_without_embedded_ai(page):
    """No ghost ChatGPT entry points, even after using the former shortcut."""
    for width, height in ((1080, 700), (840, 540), (720, 504)):
        page.set_viewport_size({'width': width, 'height': height})
        mount_built(page, offline=True)
        assert page.locator('#railAssistant').count() == 0
        assert page.locator('#aiPanel').count() == 0
        assert page.locator('.activity-rail button').count() == 7
        assert page.locator('#shortcutsDialog').count() <= 1
        expect(page.locator('#dashboardCompose')).to_be_visible()
        page.locator('#openOrganization').click()
        inside_viewport(page, '#organizationDialog')
        inside_viewport(page, '#organizationApply')
        expect(page.locator('#organizationApply')).to_be_disabled()
        page.keyboard.press('Escape')
        page.locator('#railProjectContext').click()
        inside_viewport(page, '#projectContextDialog')
        expect(page.locator('#exportProjectMarkdown')).to_be_disabled()
        expect(page.locator('#pluginHelp')).to_be_hidden()
        page.locator('#importScaffoldResponse').click()
        expect(page.locator('#quickApplyDialog')).to_be_visible()
        page.keyboard.press('Escape')
        page.keyboard.press('Control+Shift+a')
        assert page.locator('#aiPanel').count() == 0
        assert page.evaluate('document.documentElement.scrollWidth <= innerWidth')
        page.goto('about:blank')


def test_standby_preserves_open_workspace(page):
    page.clock.install()
    mount_built(page)
    expect(page.locator('#sidebarTitle')).to_have_text('Explorer')
    page.locator('#railSearch').click()
    expect(page.locator('#sidebarTitle')).to_have_text('Find in Place')
    expect(page.locator('#placeSearchInput')).to_be_focused()
    page.locator('#railExplorer').click()
    expect(page.locator('#sidebarTitle')).to_have_text('Explorer')
    page.locator('.tree-row[data-id="s1"] .tree-name').click()
    code = page.locator('#monacoHost .view-lines')
    expect(code).to_contain_text('hello')
    dialog = page.locator('#standbyDialog')
    page.clock.fast_forward(240_000)
    expect(dialog).to_be_hidden()
    page.locator('#monacoHost').dispatch_event('pointermove')
    page.clock.fast_forward(120_000)
    expect(dialog).to_be_hidden()
    page.clock.fast_forward(181_000)
    expect(dialog).to_be_visible()
    assert page.locator('#resumeWorkspace').evaluate('(element) => element === document.activeElement')
    initial = page.locator('#standbyMessage').inner_text()
    page.clock.fast_forward(8_100)
    assert page.locator('#standbyMessage').inner_text() != initial
    page.locator('#resumeWorkspace').click()
    expect(dialog).to_be_hidden()
    expect(code).to_contain_text('hello')
    expect(page.locator('#connectionState')).to_contain_text('Studio connected')
    page.clock.fast_forward(301_000)
    expect(dialog).to_be_visible()
    page.keyboard.press('Escape')
    expect(dialog).to_be_hidden()
    expect(code).to_contain_text('hello')


def test_opening_sequence_gets_out_of_the_way(page):
    mount_built(page, offline=True, preferences={'rogoal-boot': 'on'})
    boot = page.locator('#boot')
    expect(boot).to_be_visible()
    boot.click()
    expect(boot).to_have_count(0)
    page.locator('#dashboardCompose').click()
    expect(page.locator('#quickApplyDialog')).to_be_visible()
    page.keyboard.press('Escape')
    expect(page.locator('#quickApplyDialog')).to_be_hidden()
    page.locator('#layoutToggle').click()
    page.locator('#bootSetting').uncheck()
    assert page.evaluate("localStorage.getItem('rogoal-boot')") == 'off'


def main():
    with sync_playwright() as pw:
        browser = pw.chromium.launch(**launch_options())
        try:
            for test in (test_compact_chrome, test_theme_preference_migration, test_compact_split_and_layout, test_clamped_sidebar_resize, test_workspace_without_embedded_ai, test_standby_preserves_open_workspace, test_opening_sequence_gets_out_of_the_way):
                page = browser.new_page(viewport={'width': 1080, 'height': 700})
                errors = []
                page.on('pageerror', lambda error: errors.append(str(error)))
                page.on('dialog', lambda dialog: dialog.accept())
                try:
                    test(page)
                    assert not errors, str(errors)
                    print('PASS minimal UI:', test.__name__)
                finally:
                    page.close()
        finally:
            browser.close()


if __name__ == '__main__':
    main()
