<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRouter } from 'vue-router'
import { useI18n } from 'vue-i18n'
import api from '@/api'
import { usePageSeo } from '@/composables/usePageSeo'
import { useAuthStore } from '@/stores/auth'
import { useThemeStore } from '@/stores/theme'
import { useBrand } from '@/composables/useBrand'
import {
  getStartingMonthlyPrice,
  type PackageSource,
  type PublicPackage,
  type PublicRegion
} from '@/utils/publicCatalog'

defineOptions({
  name: 'PortalView'
})

const router = useRouter()
const { t, locale } = useI18n()
const authStore = useAuthStore()
const themeStore = useThemeStore()
const brand = useBrand()

// 与登录页保持一致，直接使用后台配置的品牌 logo（透明 PNG）
const logoSrc = computed(() => brand.brandLogoUrl)

const packages = ref<PublicPackage[]>([])
const regions = ref<PublicRegion[]>([])
const loading = ref(true)

const spotlightPackages = computed(() => {
  const allPackages = [...packages.value].sort((left, right) => {
    if (left.soldOut !== right.soldOut) {
      return left.soldOut ? 1 : -1
    }

    const leftPrice = getStartingMonthlyPrice(left)
    const rightPrice = getStartingMonthlyPrice(right)

    if (leftPrice !== null && rightPrice !== null && leftPrice !== rightPrice) {
      return leftPrice - rightPrice
    }

    return left.name.localeCompare(right.name, 'zh')
  })

  return allPackages.slice(0, 6)
})

// 地区只展示国家：按 ISO 国家码去重，用 Intl.DisplayNames 取本地化国家名
const countryRegions = computed(() => {
  const seen = new Map<string, string>()
  const localeTag = locale.value === 'en' ? 'en' : locale.value === 'zh-TW' ? 'zh-TW' : 'zh-CN'
  let display: Intl.DisplayNames | null = null
  try {
    display = new Intl.DisplayNames([localeTag], { type: 'region' })
  } catch {
    display = null
  }

  for (const region of regions.value) {
    const code = (region.code || '').toUpperCase()
    if (!code || seen.has(code)) continue
    const fallback = (region.name || '').split(/[\s(（-]/)[0]
    seen.set(code, display?.of(code) || fallback || code)
  }

  return [...seen.entries()]
    .map(([code, name]) => ({ code, name }))
    .sort((a, b) => a.name.localeCompare(b.name, localeTag))
})

const statCards = computed(() => [
  { key: 'packages', label: t('publicSite.portal.stats.packages'), value: String(packages.value.length) },
  { key: 'regions', label: t('publicSite.portal.stats.countries'), value: String(countryRegions.value.length) },
  { key: 'official', label: t('publicSite.portal.stats.official'), value: String(packages.value.filter(pkg => pkg.sourceType === 'official').length) },
  { key: 'market', label: t('publicSite.portal.stats.market'), value: String(packages.value.filter(pkg => pkg.sourceType === 'market').length) }
])

const featureCards = computed(() => [
  {
    key: 'free',
    icon: 'gift',
    title: t('publicSite.portal.featureFreeTitle'),
    description: t('publicSite.portal.featureFreeDescription')
  },
  {
    key: 'sponsor',
    icon: 'heart',
    title: t('publicSite.portal.featureSponsorTitle'),
    description: t('publicSite.portal.featureSponsorDescription')
  },
  {
    key: 'regions',
    icon: 'globe',
    title: t('publicSite.portal.featureRegionTitle'),
    description: t('publicSite.portal.featureRegionDescription')
  }
])

const trustChips = computed(() => [
  t('publicSite.portal.trustFree'),
  t('publicSite.portal.trustSponsor'),
  t('publicSite.portal.trustRegister')
])

const ecosystemCards = computed(() => [
  {
    key: 'official',
    source: 'official' as PackageSource,
    title: t('publicSite.portal.officialTitle'),
    description: t('publicSite.portal.officialDescription'),
    points: [
      t('publicSite.portal.officialPoint1'),
      t('publicSite.portal.officialPoint2'),
      t('publicSite.portal.officialPoint3')
    ]
  },
  {
    key: 'market',
    source: 'market' as PackageSource,
    title: t('publicSite.portal.marketTitle'),
    description: t('publicSite.portal.marketDescription'),
    points: [
      t('publicSite.portal.marketPoint1'),
      t('publicSite.portal.marketPoint2'),
      t('publicSite.portal.marketPoint3')
    ]
  }
])

const consoleActionLabel = computed(() => (
  authStore.isAuthenticated ? t('publicSite.actions.console') : t('publicSite.actions.signIn')
))

const consoleActionCompactLabel = computed(() => (
  authStore.isAuthenticated ? t('publicSite.actions.consoleCompact') : t('publicSite.actions.signIn')
))

// 深浅色主题令牌
const ui = computed(() => themeStore.isDark
  ? {
      pageText: 'text-[#e8edf6]',
      navBg: 'border-white/[0.08] bg-[#0a0e17]/75',
      badge: 'border-white/10 bg-white/[0.05] text-[#cbd8ea]',
      badgeDot: 'bg-[#7ee2b8]',
      body: 'text-[#b1bed1]',
      strong: 'text-[#f4f7fc]',
      muted: 'text-[#9dabc0]',
      primaryBtn: 'bg-[#e8eefb] text-[#0a1220] shadow-[0_12px_32px_-16px_rgba(232,238,251,0.5)] hover:bg-white',
      ghostBtn: 'border border-white/10 bg-white/[0.03] text-[#dfe6f2] hover:border-white/20 hover:bg-white/[0.07]',
      card: 'border border-white/[0.08] bg-white/[0.04]',
      cardHover: 'hover:border-white/[0.14] hover:bg-white/[0.05]',
      chip: 'border border-white/[0.08] bg-white/[0.04] text-[#c6d2e4]',
      heroCard: 'border border-white/[0.09] bg-[linear-gradient(155deg,rgba(28,42,72,0.9),rgba(10,15,26,0.92))]',
      terminal: 'border border-white/[0.07] bg-[#060a12]',
      terminalMeta: 'text-[#93a1b7]',
      glowA: 'bg-[#31518f]/40',
      glowB: 'bg-[#1c6350]/25',
      gradientText: 'bg-[linear-gradient(96deg,#f0f5ff_0%,#bdf2dc_58%,#ffe6bb_100%)]',
      sectionLabel: 'text-[#7ee2b8]',
      divider: 'border-white/[0.07]',
      ctaBand: 'border border-white/[0.09] bg-[linear-gradient(115deg,rgba(28,42,72,0.85),rgba(16,48,40,0.8))]',
      priceText: 'text-[#d8e6ff]',
      priceTextMarket: 'text-[#9fe8c8]',
      skeleton: 'bg-white/[0.05]',
      footer: 'text-[#8693a8]',
      iconWrap: 'bg-white/[0.06] text-[#e2ecff]',
      statDivider: 'divide-white/[0.07]',
      navCta: 'border border-white/[0.14] bg-white/[0.02] text-[#eef4ff] hover:border-white/25 hover:bg-white/[0.07]'
    }
  : {
      pageText: 'text-[#0f172a]',
      navBg: 'border-[#e8ecf4] bg-white/80',
      badge: 'border-[#e2e8f2] bg-white text-[#3f4d66]',
      badgeDot: 'bg-[#0f9d76]',
      body: 'text-[#4b5872]',
      strong: 'text-[#0b1220]',
      muted: 'text-[#69748a]',
      primaryBtn: 'bg-[#0f172a] text-white shadow-[0_12px_32px_-16px_rgba(15,23,42,0.6)] hover:bg-[#1c2740]',
      ghostBtn: 'border border-[#e3e9f3] bg-white text-[#26324a] hover:border-[#cfd9ea] hover:bg-[#f8fafd]',
      card: 'border border-[#e8ecf4] bg-white shadow-[0_1px_2px_rgba(16,24,40,0.04),0_18px_40px_-32px_rgba(16,24,40,0.28)]',
      cardHover: 'hover:border-[#d7e0ee] hover:shadow-[0_2px_6px_rgba(16,24,40,0.05),0_26px_50px_-32px_rgba(16,24,40,0.32)]',
      chip: 'border border-[#e8ecf4] bg-[#f7f9fd] text-[#3f4d66]',
      heroCard: 'border border-[#e6ecf7] bg-[linear-gradient(155deg,#ffffff,#f5f8ff)] shadow-[0_30px_70px_-40px_rgba(15,23,42,0.35)]',
      terminal: 'border border-[#0f172a]/10 bg-[#0c1526]',
      terminalMeta: 'text-[#8ba0c4]',
      glowA: 'bg-[#d8e6ff]/70',
      glowB: 'bg-[#d9f4e8]/70',
      gradientText: 'bg-[linear-gradient(96deg,#0f172a_0%,#0f7a5c_58%,#9a6a1f_100%)]',
      sectionLabel: 'text-[#0f7a5c]',
      divider: 'border-[#e8ecf4]',
      ctaBand: 'border border-[#e6ecf7] bg-[linear-gradient(115deg,#f4f8ff,#eefaf4)]',
      priceText: 'text-[#0f172a]',
      priceTextMarket: 'text-[#0f7a5c]',
      skeleton: 'bg-[#eef1f7]',
      footer: 'text-[#69748a]',
      iconWrap: 'bg-[#f2f6fd] text-[#0f172a]',
      statDivider: 'divide-[#e8ecf4]',
      navCta: 'border border-[#dfe5f1] bg-white text-[#0b1220] hover:border-[#cfd9ea] hover:bg-[#f7f9fd]'
    }
)

usePageSeo(() => ({
  title: `${brand.brandName} - ${brand.brandSubtitle}`,
  description: brand.brandSubtitle,
  canonical: `${window.location.origin}/`,
  keywords: t('publicSite.seo.keywords').replace(/Incudal/g, brand.brandName)
}))

// 套餐名里带「- xx赞助」，对外展示时去掉赞助者后缀
function cleanName(name: string): string {
  return (name || '')
    .replace(/\s*[（(]\s*[^（()）]{0,24}?赞助\s*[)）]\s*$/u, '')
    .replace(/\s*[-–—·|]\s*[^\s\-–—·|]{1,24}赞助\s*$/u, '')
    .replace(/\s*[（(]\s*[)）]\s*$/u, '')
    .trim()
}

function isFreePackage(pkg: PublicPackage): boolean {
  const price = getStartingMonthlyPrice(pkg)
  return price === null || price === 0
}

function getSourceChipClass(source: PackageSource): string {
  if (source === 'official') {
    return themeStore.isDark
      ? 'border border-[#9fbcff]/25 bg-[#9fbcff]/10 text-[#cbd8ea]'
      : 'border border-[#0f172a]/12 bg-[#f2f6fd] text-[#26324a]'
  }

  return themeStore.isDark
    ? 'border border-[#9fe8c8]/25 bg-[#9fe8c8]/10 text-[#9fe8c8]'
    : 'border border-[#0f7a5c]/20 bg-[#eefaf4] text-[#0f7a5c]'
}

function getSourceDotClass(source: PackageSource): string {
  return source === 'official'
    ? (themeStore.isDark ? 'bg-[#9fbcff]' : 'bg-[#0f172a]')
    : (themeStore.isDark ? 'bg-[#9fe8c8]' : 'bg-[#0f7a5c]')
}

function getInstanceChipClass(instanceType: string): string {
  if (instanceType === 'vm') {
    return themeStore.isDark
      ? 'border border-[#f4dcae]/25 bg-[#f4dcae]/10 text-[#f4dcae]'
      : 'border border-[#9a6a1f]/20 bg-[#fdf6ea] text-[#8a5c14]'
  }

  return themeStore.isDark
    ? 'border border-white/10 bg-white/[0.05] text-[#c6d2e4]'
    : 'border border-[#e8ecf4] bg-[#f7f9fd] text-[#3f4d66]'
}

function browseCatalog(source?: PackageSource): void {
  void router.push({
    path: '/market',
    query: source ? { source } : undefined
  })
}

function openPackage(pkg: PublicPackage): void {
  void router.push({
    path: '/market',
    query: {
      source: pkg.sourceType,
      package: String(pkg.id)
    }
  })
}

function goToConsole(): void {
  if (authStore.isAuthenticated) {
    const target = authStore.isAdmin ? '/admin/users' : '/dashboard'
    void router.push(target)
    return
  }

  void router.push('/login')
}

function scrollTop(): void {
  window.scrollTo({ top: 0, behavior: 'smooth' })
}

function goToRegister(): void {
  void router.push('/register')
}

async function loadCatalog(): Promise<void> {
  loading.value = true

  try {
    const [packagesResponse, regionsResponse] = await Promise.all([
      api.packages.listPublic(),
      api.packages.getPublicRegions()
    ])

    packages.value = (packagesResponse.packages || []) as unknown as PublicPackage[]
    regions.value = regionsResponse.regions || []
  } catch (error) {
    console.error('Failed to load public catalog:', error)
    packages.value = []
    regions.value = []
  } finally {
    loading.value = false
  }
}

onMounted(() => {
  void loadCatalog()
})
</script>

<template>
  <div class="portal relative min-h-screen overflow-hidden" :class="ui.pageText">
    <!-- 背景：极光渐变 + 光晕 + 细网格 + 噪点 -->
    <div class="pointer-events-none absolute inset-0 -z-10 overflow-hidden">
      <div class="portal-aurora absolute left-1/2 top-[-420px] h-[900px] w-[1400px] -translate-x-1/2"></div>
      <div class="absolute -top-64 left-1/2 h-[620px] w-[980px] -translate-x-1/2 rounded-full blur-[150px]" :class="ui.glowA"></div>
      <div class="absolute -left-40 top-[520px] h-[480px] w-[480px] rounded-full blur-[130px]" :class="ui.glowB"></div>
      <div class="absolute -right-32 top-[60px] h-[360px] w-[360px] rounded-full opacity-70 blur-[130px]" :class="ui.glowB"></div>
      <div class="absolute bottom-[-260px] left-1/2 h-[520px] w-[900px] -translate-x-1/2 rounded-full opacity-60 blur-[150px]" :class="ui.glowA"></div>
      <div class="portal-grid absolute inset-0 opacity-40"></div>
      <div class="portal-noise absolute inset-0"></div>
    </div>

    <!-- 导航 -->
    <header class="sticky top-0 z-30 border-b backdrop-blur-xl" :class="ui.navBg">
      <div class="mx-auto flex h-16 max-w-7xl items-center justify-between gap-4 px-4 sm:px-6 lg:px-8">
        <button class="flex min-w-0 items-center gap-3 text-left" @click="scrollTop()">
          <img :src="logoSrc" alt="" class="h-8 w-8 rounded-[10px] object-contain" />
          <span class="min-w-0">
            <span class="block truncate text-[15px] font-semibold tracking-tight" :class="ui.strong">{{ brand.brandName }}</span>
            <span class="block truncate text-[11.5px]" :class="ui.muted">{{ brand.brandSubtitle }}</span>
          </span>
        </button>

        <nav class="hidden items-center gap-7 text-[13px] md:flex" :class="ui.body">
          <button class="transition hover:opacity-70" @click="browseCatalog()">{{ t('publicSite.actions.browseProducts') }}</button>
          <button class="transition hover:opacity-70" @click="browseCatalog('market')">{{ t('publicSite.portal.marketTitle') }}</button>
          <a class="transition hover:opacity-70" href="mailto:ddy@svip5.de5.net">{{ t('publicSite.portal.navContact') }}</a>
        </nav>

        <div class="flex items-center gap-2">
          <button
            class="hidden h-9 w-9 items-center justify-center rounded-full border transition sm:flex"
            :class="ui.ghostBtn"
            aria-label="theme"
            @click="themeStore.toggleTheme()"
          >
            <svg v-if="themeStore.isDark" class="h-4 w-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path stroke-linecap="round" stroke-linejoin="round" stroke-width="1.8" d="M12 3v1.5M12 19.5V21M4.5 12H3m18 0h-1.5M6.3 6.3L5.3 5.3m13.4 13.4l-1-1M6.3 17.7l-1 1M17.7 6.3l1-1M16 12a4 4 0 11-8 0 4 4 0 018 0z" />
            </svg>
            <svg v-else class="h-4 w-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path stroke-linecap="round" stroke-linejoin="round" stroke-width="1.8" d="M20.5 14.5A8.5 8.5 0 019.5 3.5a8.5 8.5 0 1011 11z" />
            </svg>
          </button>

          <button
            class="inline-flex h-9 items-center rounded-full px-4 text-[13px] font-medium transition"
            :class="ui.ghostBtn"
            @click="goToConsole"
          >
            {{ consoleActionCompactLabel }}
          </button>


        </div>
      </div>
    </header>

    <!-- Hero -->
    <section class="mx-auto grid max-w-7xl gap-14 px-4 pb-10 pt-16 sm:px-6 lg:grid-cols-[1.02fr_0.98fr] lg:items-center lg:gap-20 lg:px-8 lg:pt-24">
      <div class="portal-rise max-w-xl">
        <div class="inline-flex items-center gap-2 rounded-full border px-3 py-1 text-[11px] font-medium tracking-wide" :class="ui.badge">
          <span class="portal-pulse h-1.5 w-1.5 rounded-full" :class="ui.badgeDot"></span>
          {{ t('publicSite.portal.badge') }}
        </div>

        <h1 class="mt-7 text-[2.5rem] font-semibold leading-[1.1] tracking-[-0.035em] sm:text-[3.1rem] lg:text-[3.5rem]">
          <span :class="ui.strong">{{ t('publicSite.portal.titleLead') }}</span>
          <span class="mt-1 block bg-clip-text text-transparent" :class="ui.gradientText">{{ t('publicSite.portal.titleHighlight') }}</span>
        </h1>

        <p class="mt-6 max-w-lg text-[15px] leading-7 sm:text-base sm:leading-8" :class="ui.body">
          {{ t('publicSite.portal.description') }}
        </p>

        <div class="mt-9 flex flex-col gap-3 sm:flex-row sm:items-center">
          <button
            class="portal-cta inline-flex h-11 items-center justify-center gap-2 rounded-full px-6 text-sm font-semibold transition"
            :class="ui.primaryBtn"
            @click="authStore.isAuthenticated ? goToConsole() : goToRegister()"
          >
            {{ authStore.isAuthenticated ? consoleActionLabel : t('publicSite.portal.ctaRegister') }}
            <svg class="h-4 w-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path stroke-linecap="round" stroke-linejoin="round" stroke-width="1.8" d="M13.5 4.5l6 6m0 0l-6 6m6-6h-15" />
            </svg>
          </button>

          <button
            class="inline-flex h-11 items-center justify-center rounded-full px-6 text-sm font-medium transition"
            :class="ui.ghostBtn"
            @click="browseCatalog()"
          >
            {{ t('publicSite.actions.browseProducts') }}
          </button>
        </div>

        <div class="mt-8 flex flex-wrap items-center gap-x-6 gap-y-2 text-[12.5px]" :class="ui.muted">
          <span v-for="chip in trustChips" :key="chip" class="inline-flex items-center gap-1.5">
            <svg class="h-3.5 w-3.5 opacity-70" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M5 13l4 4L19 7" />
            </svg>
            {{ chip }}
          </span>
        </div>
      </div>

      <!-- 右侧：终端 + 浮动标签 -->
      <div class="portal-rise portal-delay-1 relative">
        <div class="portal-card-hover relative overflow-hidden rounded-[26px] p-6 sm:p-7" :class="ui.heroCard">
          <div class="flex items-start justify-between gap-4">
            <div>
              <div class="text-[10px] font-semibold uppercase tracking-[0.22em]" :class="ui.sectionLabel">
                {{ t('publicSite.portal.previewLabel') }}
              </div>
              <div class="mt-2 text-lg font-semibold tracking-tight" :class="ui.strong">
                {{ t('publicSite.portal.previewTitle') }}
              </div>
            </div>
            <span class="rounded-full px-2.5 py-1 text-[10px] font-medium tracking-wide" :class="ui.chip">Incus</span>
          </div>

          <div class="mt-5 overflow-hidden rounded-2xl" :class="ui.terminal">
            <div class="flex items-center gap-1.5 border-b border-white/[0.06] px-4 py-2.5">
              <span class="h-2 w-2 rounded-full bg-[#ff6b6b]/70"></span>
              <span class="h-2 w-2 rounded-full bg-[#ffd166]/70"></span>
              <span class="h-2 w-2 rounded-full bg-[#7ee2b8]/70"></span>
              <span class="ml-2 text-[10px]" :class="ui.terminalMeta">root@incudal — incus</span>
            </div>
            <div class="space-y-1.5 px-4 py-4 font-mono text-[12.5px] leading-6 text-[#dee8f7]">
              <div><span class="text-[#9fbcff]">$</span> incus launch alpine:3.22 free-vps</div>
              <div class="text-[#93a1b7]">Creating free-vps ................ done</div>
              <div class="text-[#93a1b7]"># 开机 / 重装 / 端口 / 流量，一处管理</div>
              <div class="text-[#9fe8c8]"># 免费额度 · 申请后开通</div>
            </div>
          </div>

          <div class="mt-4 flex items-center justify-between text-[11.5px]" :class="ui.muted">
            <span class="inline-flex items-center gap-2">
              <span class="h-1.5 w-1.5 rounded-full bg-[#9fe8c8]"></span>
              {{ t('publicSite.portal.trustFree') }} · {{ t('publicSite.portal.trustRegister') }}
            </span>
            <span class="font-mono text-[10.5px] tracking-wide" :class="ui.terminalMeta">alpine · debian · ubuntu</span>
          </div>
        </div>
      </div>
    </section>

    <!-- 数据条 -->
    <section class="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
      <div class="grid grid-cols-2 overflow-hidden rounded-3xl sm:grid-cols-4" :class="ui.card">
        <div
          v-for="(item, index) in statCards"
          :key="item.key"
          class="px-5 py-6 sm:px-7"
          :class="[index > 0 ? 'border-l' : '', index > 1 ? 'border-t sm:border-t-0' : '', ui.divider]"
        >
          <div class="text-2xl font-semibold tracking-tight sm:text-[28px]" :class="ui.strong">{{ item.value }}</div>
          <div class="mt-1 text-[12.5px]" :class="ui.muted">{{ item.label }}</div>
        </div>
      </div>
    </section>

    <!-- 特性 -->
    <section class="mx-auto max-w-7xl px-4 py-20 sm:px-6 lg:px-8">
      <div class="grid gap-4 sm:grid-cols-3">
        <article
          v-for="(card, index) in featureCards"
          :key="card.key"
          class="portal-card-hover rounded-3xl p-7"
          :class="[ui.card, ui.cardHover, index === 1 ? 'portal-delay-1' : index === 2 ? 'portal-delay-2' : '']"
        >
          <div class="flex h-10 w-10 items-center justify-center rounded-xl" :class="ui.iconWrap">
            <svg v-if="card.icon === 'gift'" class="h-[18px] w-[18px]" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path stroke-linecap="round" stroke-linejoin="round" stroke-width="1.6" d="M20 12v8H4v-8M2 8h20v4H2zM12 8v12M12 8s-1.5-4-4-4a2 2 0 000 4m4 0s1.5-4 4-4a2 2 0 010 4" />
            </svg>
            <svg v-else-if="card.icon === 'heart'" class="h-[18px] w-[18px]" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path stroke-linecap="round" stroke-linejoin="round" stroke-width="1.6" d="M12 20s-7-4.6-7-9.4A4.1 4.1 0 0112 8a4.1 4.1 0 017 2.6C19 15.4 12 20 12 20z" />
            </svg>
            <svg v-else class="h-[18px] w-[18px]" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path stroke-linecap="round" stroke-linejoin="round" stroke-width="1.6" d="M12 3a9 9 0 100 18 9 9 0 000-18zM3 12h18M12 3c2.5 2.6 2.5 15.4 0 18M12 3c-2.5 2.6-2.5 15.4 0 18" />
            </svg>
          </div>
          <h3 class="mt-5 text-[15px] font-semibold tracking-tight" :class="ui.strong">{{ card.title }}</h3>
          <p class="mt-2 text-[13.5px] leading-6" :class="ui.body">{{ card.description }}</p>
        </article>
      </div>
    </section>

    <!-- 地区 -->
    <section v-if="countryRegions.length > 0" class="mx-auto max-w-7xl px-4 pb-20 sm:px-6 lg:px-8">
      <div class="flex flex-col gap-6 rounded-3xl px-7 py-7 lg:flex-row lg:items-center lg:justify-between" :class="ui.card">
        <div class="max-w-md">
          <div class="text-[10px] font-semibold uppercase tracking-[0.22em]" :class="ui.sectionLabel">
            {{ t('publicSite.portal.regionLabel') }}
          </div>
          <h3 class="mt-2 text-lg font-semibold tracking-tight" :class="ui.strong">{{ t('publicSite.portal.regionTitle') }}</h3>
          <p class="mt-1.5 text-[13px] leading-6" :class="ui.body">{{ t('publicSite.portal.regionDescription') }}</p>
        </div>
        <div class="flex flex-wrap gap-2">
          <span
            v-for="region in countryRegions"
            :key="region.code"
            class="rounded-full px-3 py-1.5 text-[12px]"
            :class="ui.chip"
          >
            {{ region.name }}
          </span>
        </div>
      </div>
    </section>

    <!-- 产品线 -->
    <section class="mx-auto max-w-7xl px-4 pb-6 sm:px-6 lg:px-8">
      <div class="max-w-2xl">
        <div class="text-[10px] font-semibold uppercase tracking-[0.22em]" :class="ui.sectionLabel">
          {{ t('publicSite.portal.catalogLabel') }}
        </div>
        <h2 class="mt-3 text-[1.9rem] font-semibold leading-tight tracking-[-0.025em] sm:text-[2.15rem]" :class="ui.strong">
          {{ t('publicSite.portal.catalogTitle') }}
        </h2>
        <p class="mt-3 text-[14.5px] leading-7" :class="ui.body">{{ t('publicSite.portal.catalogDescription') }}</p>
      </div>

      <div class="mt-9 grid gap-5 lg:grid-cols-2">
        <article
          v-for="line in ecosystemCards"
          :key="line.key"
          class="portal-card-hover flex flex-col rounded-3xl p-7"
          :class="[ui.card, ui.cardHover]"
        >
          <div class="flex items-center justify-between gap-3">
            <h3 class="text-[17px] font-semibold tracking-tight" :class="ui.strong">{{ line.title }}</h3>
            <span class="rounded-full px-2.5 py-1 text-[10.5px] font-medium" :class="getSourceChipClass(line.source)">
              {{ line.source === 'official' ? t('publicSite.market.official') : t('publicSite.market.market') }}
            </span>
          </div>

          <p class="mt-3 text-[13.5px] leading-6" :class="ui.body">{{ line.description }}</p>

          <ul class="mt-5 space-y-2.5 text-[13.5px]" :class="ui.body">
            <li v-for="point in line.points" :key="point" class="flex items-start gap-2.5">
              <span class="mt-[7px] h-1 w-1 shrink-0 rounded-full" :class="getSourceDotClass(line.source)"></span>
              <span class="leading-6">{{ point }}</span>
            </li>
          </ul>

          <div class="mt-6 pt-1">
            <button
              class="inline-flex h-9 items-center gap-2 rounded-full px-4 text-[13px] font-medium transition"
              :class="ui.ghostBtn"
              @click="browseCatalog(line.source)"
            >
              {{ line.source === 'official' ? t('publicSite.actions.browseOfficial') : t('publicSite.actions.browseMarket') }}
              <svg class="h-3.5 w-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                <path stroke-linecap="round" stroke-linejoin="round" stroke-width="1.8" d="M13.5 4.5l6 6m0 0l-6 6m6-6h-15" />
              </svg>
            </button>
          </div>
        </article>
      </div>
    </section>

    <!-- 套餐 -->
    <section class="mx-auto max-w-7xl px-4 py-16 sm:px-6 lg:px-8">
      <div class="flex flex-col gap-5 lg:flex-row lg:items-end lg:justify-between">
        <div class="max-w-xl">
          <div class="text-[10px] font-semibold uppercase tracking-[0.22em]" :class="ui.sectionLabel">
            {{ t('publicSite.portal.browseLabel') }}
          </div>
          <h2 class="mt-3 text-[1.9rem] font-semibold leading-tight tracking-[-0.025em] sm:text-[2.15rem]" :class="ui.strong">
            {{ t('publicSite.portal.browseTitle') }}
          </h2>
          <p class="mt-3 text-[14.5px] leading-7" :class="ui.body">{{ t('publicSite.portal.browseDescription') }}</p>
        </div>

        <button
          class="portal-cta inline-flex h-10 shrink-0 items-center justify-center gap-2 rounded-full px-5 text-[13px] font-semibold transition"
          :class="ui.primaryBtn"
          @click="browseCatalog()"
        >
          {{ t('publicSite.actions.browseProducts') }}
        </button>
      </div>

      <div class="mt-9 grid gap-4 sm:grid-cols-2 xl:grid-cols-3">
        <template v-if="loading">
          <div v-for="index in 6" :key="index" class="h-48 animate-pulse rounded-3xl" :class="ui.skeleton"></div>
        </template>

        <template v-else-if="spotlightPackages.length > 0">
          <button
            v-for="pkg in spotlightPackages"
            :key="pkg.id"
            class="portal-card-hover group flex h-full flex-col rounded-3xl p-6 text-left"
            :class="[ui.card, ui.cardHover]"
            @click="openPackage(pkg)"
          >
            <div class="flex items-center justify-between gap-2">
              <div class="flex flex-wrap items-center gap-1.5">
                <span class="rounded-full px-2 py-0.5 text-[10px] font-medium" :class="getSourceChipClass(pkg.sourceType)">
                  {{ pkg.sourceType === 'official' ? t('publicSite.market.official') : t('publicSite.market.market') }}
                </span>
                <span class="rounded-full px-2 py-0.5 text-[10px] font-medium" :class="getInstanceChipClass(pkg.instance_type)">
                  {{ pkg.instance_type === 'vm' ? 'KVM' : 'LXC' }}
                </span>
              </div>
              <span v-if="pkg.soldOut" class="text-[10px]" :class="ui.muted">{{ t('publicSite.portal.soldOut') }}</span>
              <span v-else-if="isFreePackage(pkg)" class="text-[10px] font-semibold text-[#0f7a5c]">{{ t('publicSite.portal.freeBadge') }}</span>
            </div>

            <h3 class="mt-4 line-clamp-1 text-[15px] font-semibold tracking-tight" :class="ui.strong">{{ cleanName(pkg.name) }}</h3>

            <div class="mt-auto flex items-center justify-end border-t pt-4" :class="ui.divider">
              <span class="inline-flex items-center gap-1 text-[12px] transition-all group-hover:gap-1.5" :class="ui.muted">
                {{ t('publicSite.actions.viewCatalog') }}
                <svg class="h-3.5 w-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path stroke-linecap="round" stroke-linejoin="round" stroke-width="1.8" d="M9 5l7 7-7 7" />
                </svg>
              </span>
            </div>
          </button>
        </template>

        <div
          v-else
          class="col-span-full rounded-3xl border border-dashed px-6 py-14 text-center text-sm"
          :class="[ui.card, ui.muted]"
        >
          {{ t('publicSite.portal.emptyPackages') }}
        </div>
      </div>
    </section>

    <!-- CTA -->
    <section class="mx-auto max-w-7xl px-4 pb-20 sm:px-6 lg:px-8">
      <div class="overflow-hidden rounded-[28px] px-7 py-10 sm:px-12" :class="ui.ctaBand">
        <div class="flex flex-col items-start justify-between gap-7 lg:flex-row lg:items-center">
          <div class="max-w-lg">
            <h2 class="text-[1.6rem] font-semibold leading-tight tracking-[-0.02em] sm:text-[1.85rem]" :class="ui.strong">
              {{ t('publicSite.portal.ctaTitle') }}
            </h2>
            <p class="mt-2.5 text-[13.5px] leading-6" :class="ui.body">{{ t('publicSite.portal.ctaDescription') }}</p>
          </div>
          <div class="flex flex-col gap-3 sm:flex-row">
            <button
              v-if="!authStore.isAuthenticated"
              class="portal-cta inline-flex h-11 items-center justify-center rounded-full px-6 text-sm font-semibold transition"
              :class="ui.primaryBtn"
              @click="goToRegister"
            >
              {{ t('publicSite.portal.ctaRegister') }}
            </button>
            <button
              class="inline-flex h-11 items-center justify-center rounded-full px-6 text-sm font-medium transition"
              :class="ui.ghostBtn"
              @click="goToConsole"
            >
              {{ consoleActionLabel }}
            </button>
          </div>
        </div>
      </div>
    </section>

    <!-- 页脚 -->
    <footer class="border-t" :class="ui.divider">
      <div class="mx-auto flex max-w-7xl flex-col gap-5 px-4 py-9 text-[12.5px] sm:flex-row sm:items-center sm:justify-between sm:px-6 lg:px-8">
        <div class="flex flex-col gap-2">
          <div class="flex items-center gap-3" :class="ui.footer">
            <img :src="logoSrc" alt="" class="h-6 w-6 rounded-md object-contain" />
            <span>{{ brand.brandName }} · {{ t('publicSite.portal.footerNote') }}</span>
          </div>
          <p class="mt-0.5 max-w-md text-[12.5px] leading-5" :class="ui.body">{{ t('publicSite.portal.sponsorThanks') }}</p>
        </div>
        <div class="flex flex-wrap items-center gap-6" :class="ui.footer">
          <button class="transition hover:opacity-70" @click="browseCatalog()">{{ t('publicSite.actions.browseProducts') }}</button>
          <button class="transition hover:opacity-70" @click="goToConsole">{{ consoleActionCompactLabel }}</button>
          <a class="transition hover:opacity-70" href="mailto:ddy@svip5.de5.net">ddy@svip5.de5.net</a>
        </div>
      </div>
    </footer>
  </div>
</template>

<style scoped>
.portal-grid {
  background-image:
    linear-gradient(to right, rgba(127, 140, 166, 0.09) 1px, transparent 1px),
    linear-gradient(to bottom, rgba(127, 140, 166, 0.09) 1px, transparent 1px);
  background-size: 64px 64px;
  mask-image: radial-gradient(ellipse 75% 55% at 50% 0%, #000 35%, transparent 100%);
  -webkit-mask-image: radial-gradient(ellipse 75% 55% at 50% 0%, #000 35%, transparent 100%);
}

.portal-aurora {
  background:
    conic-gradient(from 210deg at 50% 50%,
      rgba(126, 169, 255, 0.20),
      rgba(126, 226, 184, 0.14),
      rgba(126, 169, 255, 0.18),
      rgba(126, 226, 184, 0.10),
      rgba(126, 169, 255, 0.20));
  filter: blur(100px) saturate(110%);
  opacity: 0.45;
  animation: portal-drift 42s linear infinite;
}

.portal-noise {
  background-image: url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='160' height='160'%3E%3Cfilter id='n'%3E%3CfeTurbulence type='fractalNoise' baseFrequency='0.85' numOctaves='2' stitchTiles='stitch'/%3E%3C/filter%3E%3Crect width='160' height='160' filter='url(%23n)' opacity='0.32'/%3E%3C/svg%3E");
  opacity: 0.05;
  mix-blend-mode: overlay;
}

@keyframes portal-drift {
  from { transform: translateX(-50%) rotate(0deg) scale(1); }
  50%  { transform: translateX(-50%) rotate(180deg) scale(1.06); }
  to   { transform: translateX(-50%) rotate(360deg) scale(1); }
}

.portal-rise {
  animation: portal-rise 0.75s cubic-bezier(0.22, 1, 0.36, 1) both;
}

.portal-delay-1 {
  animation-delay: 0.1s;
}

.portal-delay-2 {
  animation-delay: 0.2s;
}

@keyframes portal-rise {
  from {
    opacity: 0;
    transform: translateY(16px);
  }
  to {
    opacity: 1;
    transform: translateY(0);
  }
}

.portal-card-hover {
  transition:
    transform 0.3s cubic-bezier(0.22, 1, 0.36, 1),
    box-shadow 0.3s ease,
    border-color 0.3s ease,
    background-color 0.3s ease;
}

.portal-card-hover:hover {
  transform: translateY(-2px);
}

.portal-cta {
  transition:
    transform 0.2s ease,
    background-color 0.2s ease,
    box-shadow 0.2s ease;
}

.portal-cta:hover {
  transform: translateY(-1px);
}

.portal-pulse {
  box-shadow: 0 0 0 0 rgba(126, 226, 184, 0.55);
  animation: portal-pulse 2.6s infinite;
}

@keyframes portal-pulse {
  0% {
    box-shadow: 0 0 0 0 rgba(126, 226, 184, 0.5);
  }
  70% {
    box-shadow: 0 0 0 7px rgba(126, 226, 184, 0);
  }
  100% {
    box-shadow: 0 0 0 0 rgba(126, 226, 184, 0);
  }
}

@media (prefers-reduced-motion: reduce) {
  .portal-rise,
  .portal-aurora,
  .portal-pulse,
  .portal-card-hover,
  .portal-cta {
    animation: none !important;
    transition: none !important;
  }
}
</style>
