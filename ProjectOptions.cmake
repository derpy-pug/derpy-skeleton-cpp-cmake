include(cmake/SystemLink.cmake)
include(cmake/LibFuzzer.cmake)
include(CMakeDependentOption)
include(CheckCXXCompilerFlag)


include(CheckCXXSourceCompiles)


macro(derpy_skeleton_cpp_cmake_supports_sanitizers)
  # Emscripten doesn't support sanitizers
  if(EMSCRIPTEN)
    set(SUPPORTS_UBSAN OFF)
    set(SUPPORTS_ASAN OFF)
  elseif((CMAKE_CXX_COMPILER_ID MATCHES ".*Clang.*" OR CMAKE_CXX_COMPILER_ID MATCHES ".*GNU.*") AND NOT WIN32)

    message(STATUS "Sanity checking UndefinedBehaviorSanitizer, it should be supported on this platform")
    set(TEST_PROGRAM "int main() { return 0; }")

    # Check if UndefinedBehaviorSanitizer works at link time
    set(CMAKE_REQUIRED_FLAGS "-fsanitize=undefined")
    set(CMAKE_REQUIRED_LINK_OPTIONS "-fsanitize=undefined")
    check_cxx_source_compiles("${TEST_PROGRAM}" HAS_UBSAN_LINK_SUPPORT)

    if(HAS_UBSAN_LINK_SUPPORT)
      message(STATUS "UndefinedBehaviorSanitizer is supported at both compile and link time.")
      set(SUPPORTS_UBSAN ON)
    else()
      message(WARNING "UndefinedBehaviorSanitizer is NOT supported at link time.")
      set(SUPPORTS_UBSAN OFF)
    endif()
  else()
    set(SUPPORTS_UBSAN OFF)
  endif()

  if((CMAKE_CXX_COMPILER_ID MATCHES ".*Clang.*" OR CMAKE_CXX_COMPILER_ID MATCHES ".*GNU.*") AND WIN32)
    set(SUPPORTS_ASAN OFF)
  else()
    if (NOT WIN32)
      message(STATUS "Sanity checking AddressSanitizer, it should be supported on this platform")
      set(TEST_PROGRAM "int main() { return 0; }")

      # Check if AddressSanitizer works at link time
      set(CMAKE_REQUIRED_FLAGS "-fsanitize=address")
      set(CMAKE_REQUIRED_LINK_OPTIONS "-fsanitize=address")
      check_cxx_source_compiles("${TEST_PROGRAM}" HAS_ASAN_LINK_SUPPORT)

      if(HAS_ASAN_LINK_SUPPORT)
        message(STATUS "AddressSanitizer is supported at both compile and link time.")
        set(SUPPORTS_ASAN ON)
      else()
        message(WARNING "AddressSanitizer is NOT supported at link time.")
        set(SUPPORTS_ASAN OFF)
      endif()
    else()
      set(SUPPORTS_ASAN ON)
    endif()
  endif()
endmacro()

macro(derpy_skeleton_cpp_cmake_setup_options)
  option(derpy_skeleton_cpp_cmake_ENABLE_HARDENING "Enable hardening" ON)
  option(derpy_skeleton_cpp_cmake_ENABLE_COVERAGE "Enable coverage reporting" OFF)
  cmake_dependent_option(
    derpy_skeleton_cpp_cmake_ENABLE_GLOBAL_HARDENING
    "Attempt to push hardening options to built dependencies"
    ON
    derpy_skeleton_cpp_cmake_ENABLE_HARDENING
    OFF)

  derpy_skeleton_cpp_cmake_supports_sanitizers()

  if(NOT PROJECT_IS_TOP_LEVEL OR derpy_skeleton_cpp_cmake_PACKAGING_MAINTAINER_MODE)
    option(derpy_skeleton_cpp_cmake_ENABLE_IPO "Enable IPO/LTO" OFF)
    option(derpy_skeleton_cpp_cmake_WARNINGS_AS_ERRORS "Treat Warnings As Errors" OFF)
    option(derpy_skeleton_cpp_cmake_ENABLE_USER_LINKER "Enable user-selected linker" OFF)
    option(derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_ADDRESS "Enable address sanitizer" OFF)
    option(derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_LEAK "Enable leak sanitizer" OFF)
    option(derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_UNDEFINED "Enable undefined sanitizer" OFF)
    option(derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_THREAD "Enable thread sanitizer" OFF)
    option(derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_MEMORY "Enable memory sanitizer" OFF)
    option(derpy_skeleton_cpp_cmake_ENABLE_UNITY_BUILD "Enable unity builds" OFF)
    option(derpy_skeleton_cpp_cmake_ENABLE_CLANG_TIDY "Enable clang-tidy" OFF)
    option(derpy_skeleton_cpp_cmake_ENABLE_CPPCHECK "Enable cpp-check analysis" OFF)
    option(derpy_skeleton_cpp_cmake_ENABLE_PCH "Enable precompiled headers" OFF)
    option(derpy_skeleton_cpp_cmake_ENABLE_CACHE "Enable ccache" OFF)
  else()
    option(derpy_skeleton_cpp_cmake_ENABLE_IPO "Enable IPO/LTO" ON)
    option(derpy_skeleton_cpp_cmake_WARNINGS_AS_ERRORS "Treat Warnings As Errors" ON)
    option(derpy_skeleton_cpp_cmake_ENABLE_USER_LINKER "Enable user-selected linker" OFF)
    option(derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_ADDRESS "Enable address sanitizer" ${SUPPORTS_ASAN})
    option(derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_LEAK "Enable leak sanitizer" OFF)
    option(derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_UNDEFINED "Enable undefined sanitizer" ${SUPPORTS_UBSAN})
    option(derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_THREAD "Enable thread sanitizer" OFF)
    option(derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_MEMORY "Enable memory sanitizer" OFF)
    option(derpy_skeleton_cpp_cmake_ENABLE_UNITY_BUILD "Enable unity builds" OFF)
    option(derpy_skeleton_cpp_cmake_ENABLE_CLANG_TIDY "Enable clang-tidy" ON)
    option(derpy_skeleton_cpp_cmake_ENABLE_CPPCHECK "Enable cpp-check analysis" ON)
    option(derpy_skeleton_cpp_cmake_ENABLE_PCH "Enable precompiled headers" OFF)
    option(derpy_skeleton_cpp_cmake_ENABLE_CACHE "Enable ccache" ON)
  endif()

  if(NOT PROJECT_IS_TOP_LEVEL)
    mark_as_advanced(
      derpy_skeleton_cpp_cmake_ENABLE_IPO
      derpy_skeleton_cpp_cmake_WARNINGS_AS_ERRORS
      derpy_skeleton_cpp_cmake_ENABLE_USER_LINKER
      derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_ADDRESS
      derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_LEAK
      derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_UNDEFINED
      derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_THREAD
      derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_MEMORY
      derpy_skeleton_cpp_cmake_ENABLE_UNITY_BUILD
      derpy_skeleton_cpp_cmake_ENABLE_CLANG_TIDY
      derpy_skeleton_cpp_cmake_ENABLE_CPPCHECK
      derpy_skeleton_cpp_cmake_ENABLE_COVERAGE
      derpy_skeleton_cpp_cmake_ENABLE_PCH
      derpy_skeleton_cpp_cmake_ENABLE_CACHE)
  endif()

  derpy_skeleton_cpp_cmake_check_libfuzzer_support(LIBFUZZER_SUPPORTED)
  if(LIBFUZZER_SUPPORTED AND (derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_ADDRESS OR derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_THREAD OR derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_UNDEFINED))
    set(DEFAULT_FUZZER ON)
  else()
    set(DEFAULT_FUZZER OFF)
  endif()

  option(derpy_skeleton_cpp_cmake_BUILD_FUZZ_TESTS "Enable fuzz testing executable" ${DEFAULT_FUZZER})

endmacro()

macro(derpy_skeleton_cpp_cmake_global_options)
  if(derpy_skeleton_cpp_cmake_ENABLE_IPO)
    include(cmake/InterproceduralOptimization.cmake)
    derpy_skeleton_cpp_cmake_enable_ipo()
  endif()

  derpy_skeleton_cpp_cmake_supports_sanitizers()

  if(derpy_skeleton_cpp_cmake_ENABLE_HARDENING AND derpy_skeleton_cpp_cmake_ENABLE_GLOBAL_HARDENING)
    include(cmake/Hardening.cmake)
    if(NOT SUPPORTS_UBSAN 
       OR derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_UNDEFINED
       OR derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_ADDRESS
       OR derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_THREAD
       OR derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_LEAK)
      set(ENABLE_UBSAN_MINIMAL_RUNTIME FALSE)
    else()
      set(ENABLE_UBSAN_MINIMAL_RUNTIME TRUE)
    endif()
    message("${derpy_skeleton_cpp_cmake_ENABLE_HARDENING} ${ENABLE_UBSAN_MINIMAL_RUNTIME} ${derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_UNDEFINED}")
    derpy_skeleton_cpp_cmake_enable_hardening(derpy_skeleton_cpp_cmake_options ON ${ENABLE_UBSAN_MINIMAL_RUNTIME})
  endif()
endmacro()

macro(derpy_skeleton_cpp_cmake_local_options)
  if(PROJECT_IS_TOP_LEVEL)
    include(cmake/StandardProjectSettings.cmake)
  endif()

  add_library(derpy_skeleton_cpp_cmake_warnings INTERFACE)
  add_library(derpy_skeleton_cpp_cmake_options INTERFACE)

  include(cmake/CompilerWarnings.cmake)
  derpy_skeleton_cpp_cmake_set_project_warnings(
    derpy_skeleton_cpp_cmake_warnings
    ${derpy_skeleton_cpp_cmake_WARNINGS_AS_ERRORS}
    ""
    ""
    ""
    "")

  # Linker and sanitizers not supported in Emscripten
  if(NOT EMSCRIPTEN)
    if(derpy_skeleton_cpp_cmake_ENABLE_USER_LINKER)
      include(cmake/Linker.cmake)
      derpy_skeleton_cpp_cmake_configure_linker(derpy_skeleton_cpp_cmake_options)
    endif()

    include(cmake/Sanitizers.cmake)
    derpy_skeleton_cpp_cmake_enable_sanitizers(
      derpy_skeleton_cpp_cmake_options
      ${derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_ADDRESS}
      ${derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_LEAK}
      ${derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_UNDEFINED}
      ${derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_THREAD}
      ${derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_MEMORY})
  endif()

  set_target_properties(derpy_skeleton_cpp_cmake_options PROPERTIES UNITY_BUILD ${derpy_skeleton_cpp_cmake_ENABLE_UNITY_BUILD})

  if(derpy_skeleton_cpp_cmake_ENABLE_PCH)
    target_precompile_headers(
      derpy_skeleton_cpp_cmake_options
      INTERFACE
      <vector>
      <string>
      <utility>)
  endif()

  if(derpy_skeleton_cpp_cmake_ENABLE_CACHE)
    include(cmake/Cache.cmake)
    derpy_skeleton_cpp_cmake_enable_cache()
  endif()

  include(cmake/StaticAnalyzers.cmake)
  if(derpy_skeleton_cpp_cmake_ENABLE_CLANG_TIDY)
    derpy_skeleton_cpp_cmake_enable_clang_tidy(derpy_skeleton_cpp_cmake_options ${derpy_skeleton_cpp_cmake_WARNINGS_AS_ERRORS})
  endif()

  if(derpy_skeleton_cpp_cmake_ENABLE_CPPCHECK)
    derpy_skeleton_cpp_cmake_enable_cppcheck(${derpy_skeleton_cpp_cmake_WARNINGS_AS_ERRORS} "" # override cppcheck options
    )
  endif()

  if(derpy_skeleton_cpp_cmake_ENABLE_COVERAGE)
    include(cmake/Tests.cmake)
    derpy_skeleton_cpp_cmake_enable_coverage(derpy_skeleton_cpp_cmake_options)
  endif()

  if(derpy_skeleton_cpp_cmake_WARNINGS_AS_ERRORS)
    check_cxx_compiler_flag("-Wl,--fatal-warnings" LINKER_FATAL_WARNINGS)
    if(LINKER_FATAL_WARNINGS)
      # This is not working consistently, so disabling for now
      # target_link_options(derpy_skeleton_cpp_cmake_options INTERFACE -Wl,--fatal-warnings)
    endif()
  endif()

  if(derpy_skeleton_cpp_cmake_ENABLE_HARDENING AND NOT derpy_skeleton_cpp_cmake_ENABLE_GLOBAL_HARDENING)
    include(cmake/Hardening.cmake)
    if(NOT SUPPORTS_UBSAN 
       OR derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_UNDEFINED
       OR derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_ADDRESS
       OR derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_THREAD
       OR derpy_skeleton_cpp_cmake_ENABLE_SANITIZER_LEAK)
      set(ENABLE_UBSAN_MINIMAL_RUNTIME FALSE)
    else()
      set(ENABLE_UBSAN_MINIMAL_RUNTIME TRUE)
    endif()
    derpy_skeleton_cpp_cmake_enable_hardening(derpy_skeleton_cpp_cmake_options OFF ${ENABLE_UBSAN_MINIMAL_RUNTIME})
  endif()

endmacro()
